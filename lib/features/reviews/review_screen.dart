import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/data/review_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/state/app_controller.dart';

/// Review form. The regular constructor preserves the in-memory preview flow;
/// [ReviewScreen.forTransaction] is the Firebase-backed production flow.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, this.listing, this.transaction})
    : assert(listing != null || transaction != null);

  ReviewScreen.forTransaction({
    super.key,
    required String listingId,
    required String sellerId,
    required String sellerName,
    required String offerId,
  }) : listing = null,
       transaction = ReviewTransaction(
         listingId: listingId,
         sellerId: sellerId,
         sellerName: sellerName,
         offerId: offerId,
       );

  final Listing? listing;
  final ReviewTransaction? transaction;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  var rating = 5;
  final comment = TextEditingController();

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sellerName =
        widget.transaction?.sellerName ?? widget.listing!.seller.name;
    return Scaffold(
      appBar: AppBar(title: const Text('Laisser un avis')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Comment s’est passé le retrait avec $sellerName ?',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            SegmentedButton<int>(
              segments: List.generate(
                5,
                (index) => ButtonSegment(
                  value: index + 1,
                  label: Text('${index + 1} ★'),
                ),
              ),
              selected: {rating},
              onSelectionChanged: (value) =>
                  setState(() => rating = value.single),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: comment,
              maxLength: 500,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Commentaire',
                hintText: 'Décris le retrait et l’état réel de l’article.',
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _submit,
              child: const Text('Publier l’avis'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    try {
      final transaction = widget.transaction;
      if (transaction != null) {
        await ReviewRepository().submit(
          listingId: transaction.listingId,
          sellerId: transaction.sellerId,
          offerId: transaction.offerId,
          rating: rating,
          comment: comment.text,
        );
      } else {
        final saved = context.read<AppController>().leaveReview(
          listingId: widget.listing!.id,
          rating: rating,
          comment: comment.text,
        );
        if (!saved) {
          throw const AuthException('Cet avis ne peut pas être publié.');
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
      showActionFeedback(
        context,
        message: 'Merci pour ton avis.',
        tone: ActionFeedbackTone.success,
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } on FirebaseException {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Cet avis ne peut être publié qu’après la vente confirmée.',
        tone: ActionFeedbackTone.error,
      );
    }
  }
}

class ReviewTransaction {
  const ReviewTransaction({
    required this.listingId,
    required this.sellerId,
    required this.sellerName,
    required this.offerId,
  });

  final String listingId;
  final String sellerId;
  final String sellerName;
  final String offerId;
}

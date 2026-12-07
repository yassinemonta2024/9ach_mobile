import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/data/reviews.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// Review form for a completed sale, saved in Firestore.
class ReviewScreen extends StatefulWidget {
  ReviewScreen.forTransaction({
    super.key,
    required String listingId,
    required String sellerId,
    required String sellerName,
    required String offerId,
  }) : transaction = ReviewTransaction(
         listingId: listingId,
         sellerId: sellerId,
         sellerName: sellerName,
         offerId: offerId,
       );

  final ReviewTransaction transaction;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  var rating = 5;
  final comment = TextEditingController();

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sellerName = widget.transaction.sellerName;
    return Scaffold(
      appBar: AppBar(title: const Text('Laisser un avis')),
      body: Form(
        key: _formKey,
        child: Padding(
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
              TextFormField(
                controller: comment,
                validator: validateReviewComment,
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
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      final transaction = widget.transaction;
      await submitReview(
        listingId: transaction.listingId,
        sellerId: transaction.sellerId,
        offerId: transaction.offerId,
        rating: rating,
        comment: comment.text,
      );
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

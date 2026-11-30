import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/state/app_controller.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.listing});
  final Listing listing;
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laisser un avis')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Comment s’est passé le retrait avec ${widget.listing.seller.name} ?',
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
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Commentaire',
              hintText: 'Décris le retrait et l’état réel de l’article.',
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: () {
              final saved = context.read<AppController>().leaveReview(
                listingId: widget.listing.id,
                rating: rating,
                comment: comment.text,
              );
              if (saved) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Merci pour ton avis.')),
                );
              }
            },
            child: const Text('Publier l’avis'),
          ),
        ],
      ),
    ),
  );
}

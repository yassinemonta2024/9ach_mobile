import 'package:flutter/material.dart';

import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/data/marketplace_write_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class OfferSheet extends StatefulWidget {
  const OfferSheet({super.key, required this.listing});
  final Listing listing;
  @override
  State<OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<OfferSheet> {
  late final TextEditingController amount = TextEditingController(
    text: (widget.listing.price * .9).round().toString(),
  );
  final message = TextEditingController();

  @override
  void dispose() {
    amount.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Faire une offre',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text('Prix affiché : ${price(widget.listing.price)}'),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Ton offre (TND)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: message,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Message facultatif',
            hintText: 'Ex. Je peux la récupérer demain sur le campus.',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            try {
              await MarketplaceWriteRepository().sendOffer(
                listingId: widget.listing.id,
                listingTitle: widget.listing.title,
                sellerId: widget.listing.seller.id,
                amount: double.tryParse(amount.text.replaceAll(',', '.')) ?? 0,
                message: message.text,
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              showActionFeedback(
                context,
                message: 'Offre envoyée à ${widget.listing.seller.name}.',
                tone: ActionFeedbackTone.success,
              );
            } on AuthException catch (error) {
              if (!context.mounted) return;
              showActionFeedback(
                context,
                message: error.message,
                tone: ActionFeedbackTone.error,
              );
            }
          },
          child: const Text('Envoyer l’offre'),
        ),
      ],
    ),
  );
}

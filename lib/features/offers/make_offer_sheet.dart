import 'package:flutter/material.dart';

import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/core/utils/validators.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/data/offers.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class MakeOfferSheet extends StatefulWidget {
  const MakeOfferSheet({super.key, required this.listing});
  final Listing listing;
  @override
  State<MakeOfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<MakeOfferSheet> {
  final _formKey = GlobalKey<FormState>();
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
    child: Form(
      key: _formKey,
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
          TextFormField(
            controller: amount,
            validator: validateOfferAmount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Ton offre (TND)'),
          ),
          const SizedBox(height: 12),
          TextFormField(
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
              if (!_formKey.currentState!.validate()) return;
              try {
                await sendOffer(
                  listingId: widget.listing.id,
                  listingTitle: widget.listing.title,
                  sellerId: widget.listing.seller.id,
                  amount: parsePrice(amount.text)!,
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
    ),
  );
}

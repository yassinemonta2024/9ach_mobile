import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/state/app_controller.dart';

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
          onPressed: () {
            final accepted = context.read<AppController>().submitOffer(
              listingId: widget.listing.id,
              amount: double.tryParse(amount.text.replaceAll(',', '.')) ?? 0,
              message: message.text,
            );
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  accepted
                      ? 'Offre envoyée à ${widget.listing.seller.name}.'
                      : 'Cette offre ne peut plus être envoyée.',
                ),
              ),
            );
          },
          child: const Text('Envoyer l’offre'),
        ),
      ],
    ),
  );
}

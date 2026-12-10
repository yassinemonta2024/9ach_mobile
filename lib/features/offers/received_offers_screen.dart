import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/data/offers.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/state/app_controller.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/models/models.dart';

/// Offers received on my listings (live, from AppController).
class ReceivedOffersScreen extends StatelessWidget {
  const ReceivedOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final offers = [...context.watch<AppController>().receivedOffers]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return Scaffold(
      appBar: AppBar(title: const Text('Offres reçues')),
      body: offers.isEmpty
          ? const Center(child: Text('Aucune offre reçue pour le moment.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: offers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) => _OfferCard(offer: offers[index]),
            ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final listing = context.watch<AppController>().listingById(offer.listingId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              listing?.title ?? offer.listingTitle,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              '${offer.buyerName} propose ${offer.amount.toStringAsFixed(0)} TND.',
            ),
            if (offer.message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(offer.message),
            ],
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _openChat(context),
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: const Text('Écrire à l’acheteur'),
            ),
            if (offer.status == 'pending')
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => _respond(context, false),
                    child: const Text('Refuser'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => _respond(context, true),
                    child: const Text('Accepter'),
                  ),
                ],
              )
            else
              Text(
                offer.status == 'accepted' ? 'Offre acceptée' : 'Offre refusée',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
          ],
        ),
      ),
    );
  }

  /// Opens (or starts) the conversation with the buyer about this listing.
  Future<void> _openChat(BuildContext context) async {
    final listing = await fetchListing(offer.listingId).catchError((_) => null);
    if (!context.mounted) return;
    if (listing == null) {
      showActionFeedback(
        context,
        message: 'Cette annonce n’existe plus.',
        tone: ActionFeedbackTone.error,
      );
      return;
    }
    final buyer = UserProfile(
      id: offer.buyerId,
      name: offer.buyerName,
      initials: initialsFor(offer.buyerName),
      school: '',
      field: '',
      location: '',
    );
    go(context, ChatScreen(listing: listing, otherUser: buyer));
  }

  Future<void> _respond(BuildContext context, bool accepted) async {
    try {
      await respondToOffer(
        offerId: offer.id,
        listingId: offer.listingId,
        accepted: accepted,
      );
      if (!context.mounted) return;
      showActionFeedback(
        context,
        message: accepted
            ? 'Offre acceptée : l’annonce est maintenant réservée.'
            : 'Offre refusée.',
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
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/marketplace_write_repository.dart';
import 'package:nineach/state/app_controller.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class IncomingOffersScreen extends StatelessWidget {
  const IncomingOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Connecte-toi pour voir tes offres.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Offres reçues')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: nineachFirestore
            .collection('offers')
            .where('sellerId', isEqualTo: user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les offres.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final offers = snapshot.data!.docs
              .map(IncomingOffer.fromFirestore)
              .toList();
          if (offers.isEmpty) {
            return const Center(
              child: Text('Aucune offre reçue pour le moment.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: offers.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) => _OfferCard(offer: offers[index]),
          );
        },
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final IncomingOffer offer;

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

  Future<void> _respond(BuildContext context, bool accepted) async {
    try {
      await MarketplaceWriteRepository().respondToOffer(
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

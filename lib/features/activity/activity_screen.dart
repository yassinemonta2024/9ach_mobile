import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/data/listings.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/offers/received_offers_screen.dart';
import 'package:nineach/features/listings/my_listings_screen.dart';
import 'package:nineach/features/moderation/moderation_screen.dart';
import 'package:nineach/features/reviews/review_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/state/app_controller.dart';

/// First-class marketplace activity: offers sent, offers received and a
/// direct route to all of the signed-in user's listings.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final offers = [...app.sentOffers, ...app.receivedOffers]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final pendingReceived = app.receivedOffers
        .where((offer) => offer.status == 'pending')
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Activité')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
        children: [
          const Text(
            'Tout est ici',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          const Text(
            'Suis les offres envoyées, réponds à celles reçues et gère tes annonces.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          _ActivityAction(
            icon: Icons.handshake_outlined,
            title: pendingReceived == 0
                ? 'Offres reçues'
                : '$pendingReceived offre${pendingReceived == 1 ? '' : 's'} à traiter',
            subtitle: pendingReceived == 0
                ? 'Voir et répondre aux propositions'
                : 'Réponds avant que l’article ne parte',
            onTap: () => go(context, const ReceivedOffersScreen()),
          ),
          const SizedBox(height: 10),
          _ActivityAction(
            icon: Icons.inventory_2_outlined,
            title: 'Mes annonces',
            subtitle: 'Disponibles, réservées et vendues',
            onTap: () => go(context, const MyListingsScreen()),
          ),
          const _ModeratorEntry(),
          const SizedBox(height: 26),
          const Text(
            'OFFRES RÉCENTES',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          if (offers.isEmpty)
            const _EmptyActivity()
          else
            ...offers.map(
              (offer) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OfferCard(offer: offer),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityAction extends StatelessWidget {
  const _ActivityAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    tileColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    leading: Icon(icon, color: AppColors.accentDark),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

class _ModeratorEntry extends StatelessWidget {
  const _ModeratorEntry();

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AppController>().access.isModerator) {
      return const SizedBox.shrink();
    }
    return _ActivityAction(
      icon: Icons.admin_panel_settings_outlined,
      title: 'Modération',
      subtitle: 'Traiter les signalements',
      onTap: () => go(context, const ModerationScreen()),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (offer.status) {
      'accepted' => ('Acceptée', AppColors.greenDark),
      'refused' => ('Refusée', const Color(0xFFB42318)),
      _ => ('En attente', Theme.of(context).colorScheme.tertiary),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  offer.received
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: AppColors.accentDark,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.received ? 'Offre reçue' : 'Offre envoyée',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        offer.listingTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${offer.amount.toStringAsFixed(0)} TND · $label',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!offer.received && offer.status == 'accepted')
              _ReviewAction(offer: offer),
          ],
        ),
      ),
    );
  }
}

/// "Laisser un avis" once the listing of an accepted offer is sold.
class _ReviewAction extends StatefulWidget {
  const _ReviewAction({required this.offer});

  final Offer offer;

  @override
  State<_ReviewAction> createState() => _ReviewActionState();
}

class _ReviewActionState extends State<_ReviewAction> {
  // Created once (Chapitre 5 §7.5: no new request at every rebuild).
  late final Stream<Listing?> _listing = watchListing(widget.offer.listingId);

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    if (offer.listingId.isEmpty || offer.sellerId.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<Listing?>(
      stream: _listing,
      builder: (context, snapshot) {
        if (snapshot.data?.status != ListingStatus.sold) {
          return const SizedBox.shrink();
        }
        return Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => go(
              context,
              ReviewScreen.forTransaction(
                listingId: offer.listingId,
                sellerId: offer.sellerId,
                sellerName: snapshot.data?.seller.name ?? offer.sellerName,
                offerId: offer.id,
              ),
            ),
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text('Laisser un avis'),
          ),
        );
      },
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(16),
    ),
    child: const Column(
      children: [
        Icon(Icons.receipt_long_outlined, size: 30, color: AppColors.muted),
        SizedBox(height: 8),
        Text(
          'Aucune offre pour le moment.',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 3),
        Text(
          'Tes offres envoyées et reçues apparaîtront ici.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    ),
  );
}

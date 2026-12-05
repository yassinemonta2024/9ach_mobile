import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:nineach/core/auth/account_access.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/profile/incoming_offers_screen.dart';
import 'package:nineach/features/profile/my_listings_screen.dart';
import 'package:nineach/features/moderation/moderation_screen.dart';
import 'package:nineach/features/reviews/review_screen.dart';

/// First-class marketplace activity: offers sent, offers received and a
/// direct route to all of the signed-in user's listings.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _currentUser();
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Connecte-toi pour voir ton activité.')),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore
          .collection('offers')
          .where('buyerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, sentSnapshot) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: nineachFirestore
                .collection('offers')
                .where('sellerId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, receivedSnapshot) {
              if (sentSnapshot.hasError || receivedSnapshot.hasError) {
                return const _ActivityPage(
                  error: 'Impossible de charger ton activité. Réessaie dans un instant.',
                );
              }
              if (!sentSnapshot.hasData || !receivedSnapshot.hasData) {
                return const _ActivityPage(loading: true);
              }
              final offers = [
                ...sentSnapshot.data!.docs.map(
                  (doc) => ActivityOffer.fromFirestore(doc, user.uid),
                ),
                ...receivedSnapshot.data!.docs.map(
                  (doc) => ActivityOffer.fromFirestore(doc, user.uid),
                ),
              ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
              return _ActivityPage(offers: offers);
            },
          ),
    );
  }
}

User? _currentUser() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

class ActivityOffer {
  const ActivityOffer({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.sellerId,
    required this.sellerName,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.received,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final String sellerId;
  final String sellerName;
  final double amount;
  final String status;
  final DateTime createdAt;
  final bool received;

  factory ActivityOffer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
    String currentUserId,
  ) {
    final data = document.data()!;
    return ActivityOffer(
      id: document.id,
      listingId: data['listingId'] as String? ?? '',
      listingTitle: data['listingTitle'] as String? ?? 'Annonce',
      sellerId: data['sellerId'] as String? ?? '',
      sellerName: data['sellerName'] as String? ?? 'Vendeur 9ach',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0),
      received: data['sellerId'] == currentUserId,
    );
  }
}

class _ActivityPage extends StatelessWidget {
  const _ActivityPage({
    this.offers = const [],
    this.loading = false,
    this.error,
  });

  final List<ActivityOffer> offers;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final pendingReceived = offers
        .where((offer) => offer.received && offer.status == 'pending')
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Activité')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(error!, textAlign: TextAlign.center),
              ),
            )
          : ListView(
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
                  onTap: () => go(context, const IncomingOffersScreen()),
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
                      child: _ActivityOfferCard(offer: offer),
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
    final user = _currentUser();
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore.collection('users').doc(user.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const ListTile(
            title: Text('Impossible de vérifier l’accès à la modération.'),
          );
        }
        if (!snapshot.hasData) return const SizedBox.shrink();

        final access = AccountAccess.fromFirestore(snapshot.data?.data());
        if (!access.isModerator) return const SizedBox.shrink();

        return _ActivityAction(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Modération',
          subtitle: 'Traiter les signalements',
          onTap: () => go(context, const ModerationScreen()),
        );
      },
    );
  }
}

class _ActivityOfferCard extends StatelessWidget {
  const _ActivityOfferCard({required this.offer});

  final ActivityOffer offer;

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

class _ReviewAction extends StatelessWidget {
  const _ReviewAction({required this.offer});

  final ActivityOffer offer;

  @override
  Widget build(BuildContext context) {
    if (offer.listingId.isEmpty || offer.sellerId.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore
          .collection('listings')
          .doc(offer.listingId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.data?.data()?['status'] != 'sold') {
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
                sellerName:
                    snapshot.data?.data()?['sellerName'] as String? ??
                    offer.sellerName,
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

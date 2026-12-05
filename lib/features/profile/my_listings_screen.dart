import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/firebase_marketplace_repository.dart';
import 'package:nineach/data/marketplace_write_repository.dart';
import 'package:nineach/features/profile/edit_listing_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/state/app_controller.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _currentUser();
    if (user == null) {
      // Kept for local/widget-test previews, where Firebase is not started.
      return _ListingsPage(
        listings: context
            .watch<AppController>()
            .listings
            .where(
              (listing) =>
                  listing.seller.id ==
                  context.read<AppController>().currentUserId,
            )
            .toList(),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore
          .collection('listings')
          .where('sellerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _ListingsPage(
            error:
                'Impossible de charger tes annonces. Réessaie dans un instant.',
          );
        }
        if (!snapshot.hasData) return const _ListingsPage(loading: true);
        final listings =
            snapshot.data!.docs
                .map((doc) => listingFromFirestore(doc.id, doc.data()))
                .toList()
              ..sort(
                (a, b) => (b.publishedAt ?? DateTime(0)).compareTo(
                  a.publishedAt ?? DateTime(0),
                ),
              );
        return _ListingsPage(listings: listings);
      },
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

class _ListingsPage extends StatelessWidget {
  const _ListingsPage({
    this.listings = const [],
    this.loading = false,
    this.error,
  });

  final List<Listing> listings;
  final bool loading;
  final String? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mes annonces')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(error!, textAlign: TextAlign.center),
            ),
          )
        : listings.isEmpty
        ? const Center(child: Text('Aucune annonce publiée pour le moment.'))
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
            itemCount: listings.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) => _ListingTile(listing: listings[index]),
          ),
  );
}

class _ListingTile extends StatelessWidget {
  const _ListingTile({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final status = switch (listing.status) {
      ListingStatus.active => ('Disponible', Colors.green.shade700),
      ListingStatus.reserved => (
        'Réservée',
        Theme.of(context).colorScheme.tertiary,
      ),
      ListingStatus.sold => (
        'Vendue',
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      ListingStatus.draft => (
        'Brouillon',
        Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    };
    final remoteImage = Uri.tryParse(listing.image)?.hasScheme == true;
    return ListTile(
      contentPadding: const EdgeInsets.all(12),
      tileColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: remoteImage
            ? Image.network(listing.image, width: 56, fit: BoxFit.cover)
            : Image.asset(listing.image, width: 56, fit: BoxFit.cover),
      ),
      title: Text(listing.title),
      subtitle: Text('${price(listing.price)} · ${status.$1}'),
      trailing: PopupMenuButton<_ListingAction>(
        tooltip: 'Gérer l’annonce',
        onSelected: (action) => _handleAction(context, action),
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: _ListingAction.edit,
            child: Text('Modifier'),
          ),
          if (listing.status == ListingStatus.active ||
              listing.status == ListingStatus.reserved)
            const PopupMenuItem(
              value: _ListingAction.sold,
              child: Text('Marquer comme vendue'),
            ),
          const PopupMenuItem(
            value: _ListingAction.delete,
            child: Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    _ListingAction action,
  ) async {
    if (action == _ListingAction.edit) {
      go(context, EditListingScreen(listing: listing));
      return;
    }
    final label = action == _ListingAction.sold
        ? 'marquer cette annonce comme vendue'
        : 'supprimer cette annonce';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmer l’action'),
        content: Text('Veux-tu vraiment $label ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final repository = MarketplaceWriteRepository();
      if (action == _ListingAction.sold) {
        await repository.markListingSold(listing.id);
      } else {
        await repository.deleteListing(listing.id);
      }
      if (!context.mounted) return;
      showActionFeedback(
        context,
        message: action == _ListingAction.sold
            ? 'Annonce marquée comme vendue.'
            : 'Annonce supprimée.',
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

enum _ListingAction { edit, sold, delete }

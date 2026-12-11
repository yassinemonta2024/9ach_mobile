import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/data/profile.dart';
import 'package:nineach/features/listings/edit_listing_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// All my listings (active, reserved, sold, drafts), live from Firestore.
class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final _user = currentFirebaseUserOrNull();

  // Created once, not at every rebuild (Chapitre 5 §7.5).
  late final Stream<List<Listing>>? _listings = _user == null
      ? null
      : watchSellerListings(_user.uid);

  @override
  Widget build(BuildContext context) {
    if (_listings == null) {
      return const _ListingsPage(error: 'Connecte-toi pour voir tes annonces.');
    }
    return StreamBuilder<List<Listing>>(
      stream: _listings,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _ListingsPage(
            error:
                'Impossible de charger tes annonces. Réessaie dans un instant.',
          );
        }
        if (!snapshot.hasData) return const _ListingsPage(loading: true);
        return _ListingsPage(listings: snapshot.data!);
      },
    );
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

  /// The three tabs of the spec: online (available or reserved), sold,
  /// drafts.
  static const _tabs = [
    ('Actives', {ListingStatus.active, ListingStatus.reserved}, 'active'),
    ('Vendues', {ListingStatus.sold}, 'vendue'),
    ('Brouillons', {ListingStatus.draft}, 'en brouillon'),
  ];

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: _tabs.length,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Mes annonces'),
        bottom: loading || error != null
            ? null
            : TabBar(
                tabs: [
                  for (final (label, statuses, _) in _tabs)
                    Tab(
                      text:
                          '$label (${listings.where((l) => statuses.contains(l.status)).length})',
                    ),
                ],
              ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(error!, textAlign: TextAlign.center),
              ),
            )
          : TabBarView(
              children: [
                for (final (_, statuses, adjective) in _tabs)
                  _StatusList(
                    listings: listings
                        .where((l) => statuses.contains(l.status))
                        .toList(),
                    emptyText: 'Aucune annonce $adjective pour le moment.',
                  ),
              ],
            ),
    ),
  );
}

class _StatusList extends StatelessWidget {
  const _StatusList({required this.listings, required this.emptyText});
  final List<Listing> listings;
  final String emptyText;

  @override
  Widget build(BuildContext context) => listings.isEmpty
      ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(emptyText, textAlign: TextAlign.center),
          ),
        )
      : ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
          itemCount: listings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => _ListingTile(listing: listings[index]),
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
          if (listing.status == ListingStatus.draft)
            const PopupMenuItem(
              value: _ListingAction.publish,
              child: Text('Publier maintenant'),
            ),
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
      // Chapitre 4 §3.3: open the page, wait for it to close, and read the
      // value it sends back with Navigator.pop(context, true).
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => EditListingScreen(listing: listing),
        ),
      );
      if (!context.mounted) return;
      if (saved == true) {
        showActionFeedback(
          context,
          message: 'Annonce mise à jour.',
          tone: ActionFeedbackTone.success,
        );
      }
      return;
    }
    if (action == _ListingAction.publish) {
      try {
        await publishDraft(listing.id);
        if (!context.mounted) return;
        showActionFeedback(
          context,
          message: 'Ton annonce est maintenant en ligne.',
          tone: ActionFeedbackTone.success,
        );
      } on Object catch (error) {
        debugPrint('Publish draft failed: $error');
        if (!context.mounted) return;
        showActionFeedback(
          context,
          message: 'Publication impossible. Réessaie dans un instant.',
          tone: ActionFeedbackTone.error,
        );
      }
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
      if (action == _ListingAction.sold) {
        await markListingSold(listing.id);
      } else {
        await deleteListing(listing.id);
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

enum _ListingAction { publish, edit, sold, delete }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/state/app_controller.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final mine = app.listings
        .where(
          (listing) => listing.seller.id == MockMarketplaceRepository.me.id,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Mes annonces')),
      body: mine.isEmpty
          ? const Center(child: Text('Aucune annonce publiée pour le moment.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
              itemCount: mine.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                final listing = mine[index];
                return ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  tileColor: Theme.of(context).colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      listing.image,
                      width: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: Text(listing.title),
                  subtitle: Text(
                    '${price(listing.price)} · ${listing.status == ListingStatus.draft
                        ? 'Brouillon'
                        : listing.isAvailable
                        ? 'Disponible'
                        : 'Réservé'}',
                  ),
                  trailing: listing.isAvailable
                      ? TextButton(
                          onPressed: () => app.markSold(listing.id),
                          child: const Text('Vendu'),
                        )
                      : const Icon(Icons.chevron_right),
                );
              },
            ),
    );
  }
}

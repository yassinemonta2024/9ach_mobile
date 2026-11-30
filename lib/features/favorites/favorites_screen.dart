import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/shared/widgets/empty_state.dart';
import 'package:nineach/shared/widgets/listing_masonry.dart';
import 'package:nineach/state/app_controller.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final items = app.listings
        .where((x) => app.favorites.contains(x.id))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Favoris')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.star_outline_rounded,
              title: 'Aucun favori',
              message: 'Touche l’étoile d’une annonce pour la retrouver ici.',
            )
          else
            ListingMasonry(items: items),
        ],
      ),
    );
  }
}

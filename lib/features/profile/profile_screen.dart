import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/features/favorites/favorites_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/features/profile/my_listings_screen.dart';
import 'package:nineach/features/profile/settings_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/state/app_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ProfilePage(user: MockMarketplaceRepository.me, mine: true);
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user, this.mine = false});
  final UserProfile user;
  final bool mine;
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final activeListings = app.listings
        .where((listing) => listing.seller.id == user.id && listing.isAvailable)
        .length;
    final completedPurchases = app.listings
        .where((listing) => listing.status == ListingStatus.sold)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(mine ? 'Mon profil' : user.name),
        actions: [
          if (mine)
            IconButton(
              onPressed: () => go(context, const SettingsScreen()),
              icon: const Icon(Icons.settings_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 112),
        children: [
          Row(
            children: [
              Avatar(user: user),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text('${user.field} · ${user.school}'),
                    Text(
                      '${user.rating} ★ · ${user.reviewCount} avis · ${user.location}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _ProfileStat(label: 'Annonces', value: '$activeListings'),
              _ProfileStat(label: 'Transactions', value: '$completedPurchases'),
              _ProfileStat(label: 'Favoris', value: '${app.favorites.length}'),
            ],
          ),
          const SizedBox(height: 24),
          if (mine) ...[
            _ProfileAction(
              icon: Icons.inventory_2_outlined,
              title: 'Mes annonces',
              subtitle: 'Brouillons, disponibles et vendues',
              onTap: () => go(context, const MyListingsScreen()),
            ),
            _ProfileAction(
              icon: Icons.handshake_outlined,
              title: 'Mes offres',
              subtitle:
                  '${app.offers.length} offre${app.offers.length == 1 ? '' : 's'} suivie${app.offers.length == 1 ? '' : 's'}',
              onTap: () => go(context, const MessagesScreen()),
            ),
            _ProfileAction(
              icon: Icons.bookmark_outline,
              title: 'Recherches enregistrées',
              subtitle:
                  '${app.savedSearches.length} recherche${app.savedSearches.length == 1 ? '' : 's'}',
              onTap: () => go(context, const SearchScreen()),
            ),
            _ProfileAction(
              icon: Icons.favorite_border,
              title: 'Favoris',
              subtitle: 'Articles à suivre',
              onTap: () => go(context, const FavoritesScreen()),
            ),
            _ProfileAction(
              icon: Icons.edit_outlined,
              title: 'Modifier mon profil',
              subtitle: 'Informations et préférences',
              onTap: () => go(context, const EditProfileScreen()),
            ),
          ] else
            FilledButton.icon(
              onPressed: () => go(context, const MessagesScreen()),
              icon: const Icon(Icons.forum_outlined),
              label: const Text('Contacter'),
            ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        Text(label, style: const TextStyle(color: AppColors.muted)),
      ],
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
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
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

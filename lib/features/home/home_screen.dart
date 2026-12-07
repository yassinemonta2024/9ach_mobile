import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/home/widgets/category_tab.dart';
import 'package:nineach/features/notifications/notifications_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/shared/widgets/empty_state.dart';
import 'package:nineach/shared/widgets/listing_masonry.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';
import 'package:nineach/state/app_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String selectedCategory = 'Tout';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final listings = app.listings
        .where(
          (listing) =>
              listing.isAvailable &&
              (selectedCategory == 'Tout' ||
                  listing.category == selectedCategory),
        )
        .toList();
    final categories =
        app.listings
            .map((listing) => listing.category)
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final unread = app.notifications.where((n) => !n.read).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              InkWell(
                onTap: () => _showCampusSelector(context),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        app.campus,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              SquareIconButton(
                tooltip: 'Notifications',
                icon: Icons.notifications_none_rounded,
                badge: unread > 0,
                onPressed: () => go(context, const NotificationsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Material(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => go(context, const SearchScreen()),
                    borderRadius: BorderRadius.circular(14),
                    child: const SizedBox(
                      height: 50,
                      child: Row(
                        children: [
                          SizedBox(width: 14),
                          Icon(
                            Icons.search_rounded,
                            color: AppColors.muted,
                            size: 22,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Que cherches-tu ?',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SquareIconButton(
                tooltip: 'Filtres',
                icon: Icons.tune_rounded,
                size: 50,
                onPressed: () => go(context, const SearchScreen()),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 22),
              itemBuilder: (_, index) {
                final category = index == 0
                    ? 'Tout'
                    : categories.elementAt(index - 1);
                return CategoryTab(
                  label: category,
                  selected: category == selectedCategory,
                  onTap: () => setState(() => selectedCategory = category),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          if (app.catalogLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 64),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Chargement des annonces',
                ),
              ),
            )
          else if (app.catalogError != null)
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Catalogue indisponible',
              message: app.catalogError!,
            )
          else if (listings.isEmpty)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Rien pour le moment',
              message: 'Aucune annonce dans cette catégorie.',
            )
          else
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: ListingMasonry(
                key: ValueKey(selectedCategory),
                items: listings,
              ),
            ),
        ],
      ),
    );
  }

  void _showCampusSelector(BuildContext context) {
    final current = context.read<AppController>().campus;
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['El Manar', 'Charguia', 'La Marsa']
              .map(
                (campus) => ListTile(
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: campus == current
                        ? AppColors.accent
                        : AppColors.muted,
                  ),
                  title: Text(campus),
                  trailing: campus == current
                      ? const Icon(Icons.check_rounded, color: AppColors.accent)
                      : null,
                  onTap: () {
                    context.read<AppController>().setCampus(campus);
                    Navigator.pop(sheetContext);
                  },
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

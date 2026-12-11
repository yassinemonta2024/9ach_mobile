import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/tunisian_institutions.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/features/home/widgets/category_tab.dart';
import 'package:nineach/features/notifications/notifications_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/services/search_service.dart';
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
    final institution = app.institutionFilter;
    final listings = app.listings
        .where(
          (listing) =>
              listing.isAvailable &&
              MarketplaceSearch.matchesInstitution(listing, institution) &&
              (selectedCategory == 'Tout' ||
                  listing.category == selectedCategory),
        )
        .toList();
    final institutionLabel = institution.isEmpty
        ? 'Tous les établissements'
        : institutionNamed(institution)?.label ?? institution;
    final categories =
        app.listings
            .map((listing) => listing.category)
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final unread = app.unreadNotifications;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.accent,
        semanticsLabel: 'Actualiser les annonces',
        onRefresh: app.refreshCatalog,
        child: _feed(
          context,
          app,
          listings,
          categories,
          unread,
          institution,
          institutionLabel,
        ),
      ),
    );
  }

  Widget _feed(
    BuildContext context,
    AppController app,
    List<Listing> listings,
    List<String> categories,
    int unread,
    String institution,
    String institutionLabel,
  ) {
    return ListView(
      // Always scrollable, so pull-to-refresh works even on a short list.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        Row(
          children: [
            Flexible(
              child: Semantics(
                button: true,
                label: 'Filtrer par établissement : $institutionLabel',
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => _chooseInstitution(context),
                  borderRadius: BorderRadius.circular(10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.school_rounded,
                          size: 18,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            institutionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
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
              ),
            ),
            const SizedBox(width: 12),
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
        else if (listings.isEmpty) ...[
          EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Rien pour le moment',
            message: institution.isEmpty
                ? 'Aucune annonce dans cette catégorie.'
                : 'Aucune annonce pour $institutionLabel ici.',
          ),
          if (institution.isNotEmpty)
            Center(
              child: TextButton.icon(
                onPressed: () => app.setInstitutionFilter(''),
                icon: const Icon(Icons.public_rounded),
                label: const Text('Voir tous les établissements'),
              ),
            ),
        ] else
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: ListingMasonry(
              key: ValueKey('$institution|$selectedCategory'),
              items: listings,
            ),
          ),
      ],
    );
  }

  /// Opens the institution list; '' comes back for "Tous les établissements".
  Future<void> _chooseInstitution(BuildContext context) async {
    final app = context.read<AppController>();
    final picked = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => UniversityPickerScreen(
          title: 'Filtrer par établissement',
          selected: app.institutionFilter,
          allowAll: true,
        ),
      ),
    );
    if (picked != null) app.setInstitutionFilter(picked);
  }
}

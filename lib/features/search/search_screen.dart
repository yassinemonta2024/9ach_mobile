import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/marketplace_category_repository.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/services/recommendation_service.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';
import 'package:nineach/shared/widgets/listing_card.dart';
import 'package:nineach/state/app_controller.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  String term = '';
  String? category;
  bool underFifty = false;
  bool hasSearched = false;
  bool showingSaved = false;
  final _categoryRepository = MarketplaceCategoryRepository();
  late final _activeCategories = _categoryRepository.watchActiveCategories();

  static const categoryStyles = <String, (IconData, Color)>{
    'Livres': (Icons.menu_book_rounded, Color(0xFFFBE2C6)),
    'Tech': (Icons.devices_other_rounded, Color(0xFFCFEAFF)),
    'Logement': (Icons.chair_alt_rounded, Color(0xFFDDF4DE)),
    'Mode': (Icons.checkroom_rounded, Color(0xFFF4D7E7)),
    'Fournitures': (Icons.edit_note_rounded, Color(0xFFFFEAB3)),
    'Mobilité': (Icons.directions_bike_rounded, Color(0xFFD8EBFF)),
    'Sport & loisirs': (Icons.sports_basketball_rounded, Color(0xFFE4DEF8)),
    'Jeux & consoles': (Icons.sports_esports_rounded, Color(0xFFDDF4EE)),
    'Beauté & soins': (Icons.spa_rounded, Color(0xFFFBE0D5)),
    'Maison & cuisine': (Icons.kitchen_outlined, Color(0xFFFFE7B6)),
    'Autres': (Icons.more_horiz_rounded, Color(0xFFE7EBF0)),
  };

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void updateTerm(String value) {
    setState(() {
      term = value;
      hasSearched = hasSearched || value.trim().isNotEmpty;
    });
  }

  void useSearch(String value) {
    controller.text = value;
    controller.selection = TextSelection.collapsed(offset: value.length);
    setState(() {
      term = value;
      hasSearched = true;
    });
  }

  void clearSearch() {
    controller.clear();
    setState(() {
      term = '';
      category = null;
      underFifty = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final hasFilters = category != null || underFifty;
    final showResults = hasSearched || term.trim().isNotEmpty || hasFilters;
    final items = MarketplaceDiscovery.search(
      app.listings,
      query: term,
      category: category,
      maxPrice: underFifty ? 50 : null,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Row(
                children: [
                  if (Navigator.canPop(context)) ...[
                    SquareIconButton(
                      tooltip: 'Retour',
                      icon: Icons.chevron_left_rounded,
                      background: Colors.white,
                      border: true,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const SizedBox(width: 14),
                  ],
                  const Expanded(
                    child: Text(
                      'Recherche',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                      ),
                    ),
                  ),
                  SquareIconButton(
                    tooltip: 'Enregistrer cette recherche',
                    icon: app.savedSearches.contains(term.trim())
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    foreground: app.savedSearches.contains(term.trim())
                        ? AppColors.accent
                        : AppColors.ink,
                    onPressed: () {
                      if (term.trim().isEmpty) return;
                      app.toggleSavedSearch(term.trim());
                      setState(() => showingSaved = true);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: controller,
                autofocus: Navigator.canPop(context),
                onChanged: updateTerm,
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) app.saveSearch(value.trim());
                },
                decoration: InputDecoration(
                  hintText: 'Rechercher un article, vendeur ou marque',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Effacer la recherche',
                    onPressed: term.isEmpty ? null : clearSearch,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            StreamBuilder<List<MarketplaceCategory>>(
              stream: _activeCategories,
              builder: (context, categorySnapshot) {
                final categories =
                    categorySnapshot.data ??
                    MarketplaceCategoryRepository.defaultCategoryNames
                        .map(
                          (name) =>
                              MarketplaceCategory(name: name, isActive: true),
                        )
                        .toList();
                return Column(
                  children: [
                    if (categorySnapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                          'Catégories hors ligne : les valeurs par défaut sont affichées.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          FilterChip(
                            label: const Text('≤ 50 TND'),
                            selected: underFifty,
                            onSelected: (value) => setState(() {
                              underFifty = value;
                              hasSearched = true;
                            }),
                          ),
                          const SizedBox(width: 8),
                          ...categories.map(
                            (value) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(value.name),
                                selected: category == value.name,
                                onSelected: (selected) => setState(() {
                                  category = selected ? value.name : null;
                                  hasSearched = true;
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: showResults
                    ? _SearchResults(items: items, query: term)
                    : _SearchDiscovery(
                        styles: categoryStyles,
                        recent: app.recentSearches,
                        saved: app.savedSearches.toList(),
                        showingSaved: showingSaved,
                        onTabChanged: (value) =>
                            setState(() => showingSaved = value),
                        onSearchSelected: useSearch,
                        onCategorySelected: (value) => setState(() {
                          category = value;
                          hasSearched = true;
                        }),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchDiscovery extends StatelessWidget {
  const _SearchDiscovery({
    required this.styles,
    required this.recent,
    required this.saved,
    required this.showingSaved,
    required this.onTabChanged,
    required this.onSearchSelected,
    required this.onCategorySelected,
  });

  final Map<String, (IconData, Color)> styles;
  final List<String> recent;
  final List<String> saved;
  final bool showingSaved;
  final ValueChanged<bool> onTabChanged;
  final ValueChanged<String> onSearchSelected;
  final ValueChanged<String> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final searches = showingSaved ? saved : recent;
    return ListView(
      key: const ValueKey('search-discovery'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
      children: [
        const Text(
          'Parcourir par catégorie',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: styles.entries
                  .map(
                    (entry) => _SearchCategoryTile(
                      width: tileWidth,
                      label: entry.key,
                      icon: entry.value.$1,
                      color: entry.value.$2,
                      onTap: () => onCategorySelected(entry.key),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 30),
        Row(
          children: [
            _SearchHistoryTab(
              label: 'Recent',
              selected: !showingSaved,
              onTap: () => onTabChanged(false),
            ),
            const SizedBox(width: 26),
            _SearchHistoryTab(
              label: 'Enregistre',
              selected: showingSaved,
              onTap: () => onTabChanged(true),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (searches.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.field,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              showingSaved
                  ? 'Enregistre une recherche pour la retrouver ici.'
                  : 'Tes recherches recentes apparaitront ici.',
              style: const TextStyle(color: AppColors.ink),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: searches
                .take(6)
                .map(
                  (search) => ActionChip(
                    avatar: Icon(
                      showingSaved
                          ? Icons.bookmark_rounded
                          : Icons.history_rounded,
                      size: 17,
                    ),
                    label: Text(search),
                    onPressed: () => onSearchSelected(search),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}

class _SearchCategoryTile extends StatelessWidget {
  const _SearchCategoryTile({
    required this.width,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final double width;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        height: 92,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.ink),
            const Spacer(),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SearchHistoryTab extends StatelessWidget {
  const _SearchHistoryTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.ink : AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selected ? 54 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.items, required this.query});
  final List<Listing> items;
  final String query;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        key: ValueKey('empty-search-results'),
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.field,
                child: Icon(Icons.search_off_rounded, size: 34),
              ),
              SizedBox(height: 14),
              Text(
                'Aucune annonce ne correspond.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text(
                'Essaie une autre categorie ou un budget plus large.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      key: ValueKey('search-results-$query'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: .60,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
      ),
      itemBuilder: (_, index) => ListingCard(item: items[index]),
    );
  }
}

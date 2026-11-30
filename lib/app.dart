import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'data/mock_marketplace_repository.dart';
import 'models/marketplace_models.dart';
import 'services/recommendation_service.dart';
import 'state/app_controller.dart';

// THESIS: a clear campus marketplace that feels lively, visual, and immediate.
// OWN-WORLD: sky blue, crisp white panels, black type, and a neon action color.
// STORY: students discover nearby items, filter the shelf, then open a product
// with visual continuity. FORM: one bold message per screen; motion introduces
// the campaign, responds to filters, and carries a product into its detail.

class NineachApp extends StatelessWidget {
  const NineachApp({super.key});
  @override
  Widget build(BuildContext context) => Consumer<AppController>(
    builder: (_, app, _) => MaterialApp(
      title: '9ach!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      home: app.onboardingDone
          ? const ReferenceLoginScreen()
          : const ReferenceOnboardingScreen(),
    ),
  );
}

void go(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
String price(double value) => '${value.toStringAsFixed(0)} TND';
String conditionLabel(ListingCondition condition) => switch (condition) {
  ListingCondition.newItem => 'Neuf',
  ListingCondition.veryGood => 'Très bon état',
  ListingCondition.good => 'Bon état',
  ListingCondition.used => 'Utilisé',
};

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      style: TextStyle(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 36,
        fontWeight: FontWeight.w900,
      ),
      children: const [
        TextSpan(text: '9ach'),
        TextSpan(
          text: '!',
          style: TextStyle(color: AppColors.blue),
        ),
      ],
    ),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  final data = const [
    (Icons.storefront_outlined, 'Les bonnes affaires, à deux pas.'),
    (Icons.sell_outlined, 'Ce qui dort peut servir.'),
    (Icons.forum_outlined, 'On échange entre étudiants.'),
  ];
  void done() {
    context.read<AppController>().finishOnboarding();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = data[step];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: done, child: const Text('Passer')),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: .84, end: 1).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: CircleAvatar(
                  key: ValueKey(step),
                  radius: 72,
                  backgroundColor: step == 1
                      ? AppColors.amber
                      : Theme.of(context).colorScheme.primary,
                  child: Icon(
                    item.$1,
                    size: 68,
                    color: step == 1 ? AppColors.ink : Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 310),
                child: Text(
                  item.$2,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: const Text(
                  'Une marketplace locale pour la vie étudiante.',
                  textAlign: TextAlign.center,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: i == step ? 28 : 8,
                    height: 8,
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: i == step
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              FilledButton(
                onPressed: step == 2 ? done : () => setState(() => step++),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                child: Text(step == 2 ? 'Découvrir 9ach!' : 'Continuer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Brand(),
            const Spacer(),
            Text(
              'Bon retour sur le campus.',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            const TextField(
              decoration: InputDecoration(labelText: 'E-mail universitaire'),
            ),
            const SizedBox(height: 12),
            const TextField(
              obscureText: true,
              decoration: InputDecoration(labelText: 'Mot de passe'),
            ),
            TextButton(
              onPressed: () => go(context, const ResetScreen()),
              child: const Text('Mot de passe oublié ?'),
            ),
            FilledButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const MarketplaceShell()),
              ),
              child: const Text('Se connecter'),
            ),
            OutlinedButton(
              onPressed: () => go(context, const RegisterScreen()),
              child: const Text('Créer mon compte'),
            ),
            const Spacer(),
          ],
        ),
      ),
    ),
  );
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});
  @override
  Widget build(BuildContext context) => const FormPage(
    title: 'Rejoins ton campus.',
    fields: [
      'Nom complet',
      'E-mail universitaire',
      'Mot de passe',
      'Établissement',
      'Filière',
    ],
  );
}

class ResetScreen extends StatelessWidget {
  const ResetScreen({super.key});
  @override
  Widget build(BuildContext context) => const FormPage(
    title: 'Réinitialiser le mot de passe',
    fields: ['E-mail universitaire'],
  );
}

class MarketplaceShell extends StatefulWidget {
  const MarketplaceShell({super.key});
  @override
  State<MarketplaceShell> createState() => _MarketplaceShellState();
}

class _MarketplaceShellState extends State<MarketplaceShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      ReferenceHomeScreen(onSearch: () => setState(() => tab = 1)),
      const SearchScreen(),
      const CreateListingScreen(),
      const MessagesScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: MarketplaceNavigationBar(
        selectedIndex: tab,
        onSelected: (v) => setState(() => tab = v),
      ),
    );
  }
}

class MarketplaceNavigationBar extends StatelessWidget {
  const MarketplaceNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Accueil'),
    (Icons.search_rounded, Icons.search_rounded, 'Recherche'),
    (Icons.add_rounded, Icons.add_rounded, 'Vendre'),
    (Icons.forum_outlined, Icons.forum_rounded, 'Messages'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: SizedBox(
            height: 68,
            child: Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                return Expanded(
                  child: _MarketplaceNavigationItem(
                    icon: item.$1,
                    selectedIcon: item.$2,
                    label: item.$3,
                    selected: selectedIndex == index,
                    reduceMotion: reduceMotion,
                    onTap: () => onSelected(index),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarketplaceNavigationItem extends StatelessWidget {
  const _MarketplaceNavigationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected
        ? Colors.white
        : theme.colorScheme.onSurface.withValues(alpha: 0.68);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 9 : 5,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.ink : Colors.transparent,
                borderRadius: BorderRadius.circular(19),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: AnimatedScale(
                duration: duration,
                curve: Curves.easeOutCubic,
                scale: selected ? 1 : 0.92,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? selectedIcon : icon,
                      size: 22,
                      color: foreground,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSearch});
  final VoidCallback onSearch;
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final items = app.listings.where((x) => x.isAvailable).toList();
    final recommendations = app.recommendedListings().take(4).toList();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
        children: [
          Row(
            children: [
              const Expanded(child: Brand()),
              IconButton.filledTonal(
                tooltip: 'Notifications',
                onPressed: () => go(context, const NotificationsScreen()),
                icon: const Icon(Icons.notifications_none),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Favoris',
                onPressed: () => go(context, const FavoritesScreen()),
                icon: const Icon(Icons.favorite_border),
              ),
            ],
          ),
          Text(
            'À portée de campus',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${app.campus} · ce qui circule aujourd’hui',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showCampusSelector(context),
                icon: const Icon(Icons.location_on_outlined, size: 17),
                label: const Text('Campus'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: onSearch,
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.blue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search),
                  SizedBox(width: 10),
                  Text('Livres, laptop, lampe…'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            children: MockMarketplaceRepository.categories
                .map((x) => ActionChip(label: Text(x), onPressed: onSearch))
                .toList(),
          ),
          const SizedBox(height: 22),
          Text(
            'Recommandé pour toi',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const Text(
            'Selon tes favoris et les offres populaires sur campus',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recommendations.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: .54,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (_, i) => ListingCard(item: recommendations[i]),
          ),
          if (items.length > recommendations.length) ...[
            const SizedBox(height: 26),
            Text(
              'Nouveautés sur le campus',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: .54,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemBuilder: (_, i) =>
                  ListingCard(item: items[i], showHero: false),
            ),
          ],
        ],
      ),
    );
  }

  void _showCampusSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['El Manar', 'Charguia', 'La Marsa']
              .map(
                (campus) => ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(campus),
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

class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.item, this.showHero = true});
  final Listing item;
  final bool showHero;
  @override
  Widget build(BuildContext context) {
    final favored = context.watch<AppController>().favorites.contains(item.id);
    return InkWell(
      onTap: () {
        context.read<AppController>().recordListingView(item.id);
        go(context, DetailScreen(item: item));
      },
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: HeroMode(
                    enabled: showHero,
                    child: Hero(
                      tag: 'listing-${item.id}',
                      child: Image.asset(
                        item.image,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: IconButton.filled(
                    tooltip: favored
                        ? 'Retirer des favoris'
                        : 'Ajouter aux favoris',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: () =>
                        context.read<AppController>().toggleFavorite(item.id),
                    icon: Icon(
                      favored ? Icons.favorite : Icons.favorite_border,
                      color: favored ? AppColors.blue : null,
                    ),
                  ),
                ),
                if (item.hasPriceDrop)
                  const Positioned(
                    left: 8,
                    bottom: 8,
                    child: _ListingPill(
                      label: 'Prix baissé',
                      color: AppColors.amber,
                    ),
                  ),
                if (!item.isAvailable)
                  const Positioned(
                    left: 8,
                    bottom: 8,
                    child: _ListingPill(
                      label: 'Réservé',
                      color: Colors.black87,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                price(item.price),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              if (item.previousPrice != null) ...[
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    price(item.previousPrice!),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
            ],
          ),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '${conditionLabel(item.condition)} · ${item.location}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ListingPill extends StatelessWidget {
  const _ListingPill({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );
}

class LegacySearchScreen extends StatefulWidget {
  const LegacySearchScreen({super.key});
  @override
  State<LegacySearchScreen> createState() => _LegacySearchScreenState();
}

class _LegacySearchScreenState extends State<LegacySearchScreen> {
  String term = '';
  String? category;
  bool underFifty = false;
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final items = MarketplaceDiscovery.search(
      app.listings,
      query: term,
      category: category,
      maxPrice: underFifty ? 50 : null,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recherche'),
        actions: [
          IconButton(
            tooltip: 'Enregistrer cette recherche',
            onPressed: term.trim().isEmpty
                ? null
                : () {
                    app.toggleSavedSearch(term);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          app.savedSearches.contains(term)
                              ? 'Recherche enregistrée.'
                              : 'Recherche retirée.',
                        ),
                      ),
                    );
                  },
            icon: Icon(
              app.savedSearches.contains(term)
                  ? Icons.bookmark
                  : Icons.bookmark_border,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: TextField(
              onChanged: (v) => setState(() => term = v),
              onSubmitted: app.saveSearch,
              decoration: InputDecoration(
                hintText: 'Que cherches-tu ?',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Effacer la recherche',
                  onPressed: term.isEmpty
                      ? null
                      : () => setState(() => term = ''),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                FilterChip(
                  label: const Text('≤ 50 TND'),
                  selected: underFifty,
                  onSelected: (value) => setState(() => underFifty = value),
                ),
                const SizedBox(width: 8),
                ...MockMarketplaceRepository.categories.map(
                  (value) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(value),
                      selected: category == value,
                      onSelected: (selected) =>
                          setState(() => category = selected ? value : null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (term.isEmpty && app.recentSearches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Wrap(
                spacing: 8,
                children: app.recentSearches
                    .take(3)
                    .map(
                      (search) => ActionChip(
                        label: Text(search),
                        onPressed: () => setState(() => term = search),
                      ),
                    )
                    .toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${items.length} annonce${items.length == 1 ? '' : 's'}',
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Aucune annonce ne correspond. Essaie une autre catégorie ou un budget plus large.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
                    itemCount: items.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: .54,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                        ),
                    itemBuilder: (_, i) =>
                        ListingCard(item: items[i], showHero: false),
                  ),
          ),
        ],
      ),
    );
  }
}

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

  static const categoryStyles = <String, (IconData, Color)>{
    'Livres': (Icons.menu_book_rounded, Color(0xFFFBE2C6)),
    'Tech': (Icons.devices_other_rounded, Color(0xFFCFEAFF)),
    'Logement': (Icons.chair_alt_rounded, Color(0xFFDDF4DE)),
    'Mode': (Icons.checkroom_rounded, Color(0xFFF4D7E7)),
    'Fournitures': (Icons.edit_note_rounded, Color(0xFFFFEAB3)),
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
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'RECHERCHE',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.8,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Enregistrer cette recherche',
                    onPressed: term.trim().isEmpty
                        ? null
                        : () {
                            app.toggleSavedSearch(term.trim());
                            setState(() => showingSaved = true);
                          },
                    icon: Icon(
                      app.savedSearches.contains(term.trim())
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: controller,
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
                  ...MockMarketplaceRepository.categories.map(
                    (value) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(value),
                        selected: category == value,
                        onSelected: (selected) => setState(() {
                          category = selected ? value : null;
                          hasSearched = true;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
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
          'PARCOURIR PAR CATEGORIE',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: styles.entries
              .map(
                (entry) => _SearchCategoryTile(
                  label: entry.key,
                  icon: entry.value.$1,
                  color: entry.value.$2,
                  onTap: () => onCategorySelected(entry.key),
                ),
              )
              .toList(),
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
              color: AppColors.sky,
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
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 52) / 2,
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
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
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
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selected ? 54 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.blue,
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
                backgroundColor: AppColors.sky,
                child: Icon(Icons.search_off_rounded, size: 34),
              ),
              SizedBox(height: 14),
              Text(
                'Aucune annonce ne correspond.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w900),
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
      itemBuilder: (_, index) => ReferenceListingCard(item: items[index]),
    );
  }
}

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.item});
  final Listing item;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final listing = app.listingById(item.id) ?? item;
    final isMine = listing.seller.id == MockMarketplaceRepository.me.id;
    final related = app
        .recommendedListings()
        .where((candidate) => candidate.id != listing.id)
        .take(2)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Annonce'),
        actions: [
          if (app.comparisonIds.isNotEmpty)
            IconButton(
              tooltip: 'Comparer la sélection',
              onPressed: () => go(context, const ComparisonScreen()),
              icon: Badge(
                label: Text('${app.comparisonIds.length}'),
                child: const Icon(Icons.compare_arrows_outlined),
              ),
            ),
          IconButton(
            tooltip: 'Ajouter à la comparaison',
            onPressed: () {
              final added = app.toggleComparison(listing.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    added ? 'Ajouté à la comparaison.' : 'Compare uniquement jusqu’à trois articles de la même catégorie.',
                  ),
                ),
              );
            },
            icon: Icon(
              app.comparisonIds.contains(listing.id)
                  ? Icons.compare
                  : Icons.compare_arrows_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Partager',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Lien de l’annonce copié (démo).')),
            ),
            icon: const Icon(Icons.ios_share_outlined),
          ),
          IconButton(
            tooltip: 'Signaler',
            onPressed: () => go(context, const ReportScreen()),
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 116),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 1.05,
              child: Hero(
                tag: 'listing-${listing.id}',
                child: Image.asset(listing.image, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ListingPill(
                label: listing.isAvailable ? 'Disponible' : 'Réservé',
                color: listing.isAvailable ? AppColors.sky : Colors.black87,
              ),
              const SizedBox(width: 8),
              Text(
                '${conditionLabel(listing.condition)} · ${listing.location}',
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            listing.title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                price(listing.price),
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              if (listing.previousPrice != null) ...[
                const SizedBox(width: 8),
                Text(
                  price(listing.previousPrice!),
                  style: const TextStyle(
                    color: AppColors.muted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ],
              if (listing.isNegotiable) ...[
                const Spacer(),
                const Icon(Icons.handshake_outlined, size: 18),
                const SizedBox(width: 4),
                const Text('Négociable'),
              ],
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'À propos de l’annonce',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(listing.description),
          if (listing.specifications.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Détails',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            ...listing.specifications.entries.map(
              (entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(entry.key),
                trailing: Text(entry.value),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Avatar(user: listing.seller),
            title: Text(listing.seller.name),
            subtitle: Text(
              '${listing.seller.school} · ${listing.seller.field}\n${listing.seller.rating} ★ · ${listing.seller.reviewCount} avis',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => go(context, ProfilePage(user: listing.seller)),
          ),
          if (related.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'À découvrir aussi',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 250,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: related.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) => SizedBox(
                  width: 164,
                  child: ListingCard(item: related[index]),
                ),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => go(context, ChatScreen(item: listing)),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Contacter'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: !listing.isAvailable || isMine
                    ? null
                    : () => _showOfferSheet(context, listing),
                icon: Icon(
                  isMine ? Icons.edit_outlined : Icons.handshake_outlined,
                ),
                label: Text(isMine ? 'Mon annonce' : 'Faire une offre'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOfferSheet(BuildContext context, Listing listing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => OfferSheet(listing: listing),
    );
  }
}

class OfferSheet extends StatefulWidget {
  const OfferSheet({super.key, required this.listing});
  final Listing listing;
  @override
  State<OfferSheet> createState() => _OfferSheetState();
}

class ComparisonScreen extends StatelessWidget {
  const ComparisonScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final items = app.comparisonIds
        .map(app.listingById)
        .whereType<Listing>()
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Comparer')),
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Ajoute jusqu’à trois articles de la même catégorie depuis une annonce.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  '${items.length} article${items.length == 1 ? '' : 's'} · ${items.first.category}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                ...items.map(
                  (item) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => app.toggleComparison(item.id),
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          _ComparisonRow(
                            label: 'Prix',
                            value: price(item.price),
                          ),
                          _ComparisonRow(
                            label: 'État',
                            value: conditionLabel(item.condition),
                          ),
                          _ComparisonRow(label: 'Campus', value: item.location),
                          _ComparisonRow(
                            label: 'Vendeur',
                            value:
                                '${item.seller.rating} ★ · ${item.seller.school}',
                          ),
                          _ComparisonRow(
                            label: 'Négociation',
                            value: item.isNegotiable ? 'Possible' : 'Non',
                          ),
                          ...item.specifications.entries.map(
                            (entry) => _ComparisonRow(
                              label: entry.key,
                              value: entry.value,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _OfferSheetState extends State<OfferSheet> {
  late final TextEditingController amount = TextEditingController(
    text: (widget.listing.price * .9).round().toString(),
  );
  final message = TextEditingController();

  @override
  void dispose() {
    amount.dispose();
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Faire une offre',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text('Prix affiché : ${price(widget.listing.price)}'),
        const SizedBox(height: 16),
        TextField(
          controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Ton offre (TND)'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: message,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Message facultatif',
            hintText: 'Ex. Je peux la récupérer demain sur le campus.',
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            final accepted = context.read<AppController>().submitOffer(
              listingId: widget.listing.id,
              amount: double.tryParse(amount.text.replaceAll(',', '.')) ?? 0,
              message: message.text,
            );
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  accepted
                      ? 'Offre envoyée à ${widget.listing.seller.name}.'
                      : 'Cette offre ne peut plus être envoyée.',
                ),
              ),
            );
          },
          child: const Text('Envoyer l’offre'),
        ),
      ],
    ),
  );
}

class LegacyCreateListingScreen extends StatefulWidget {
  const LegacyCreateListingScreen({super.key});
  @override
  State<LegacyCreateListingScreen> createState() =>
      _LegacyCreateListingScreenState();
}

class _LegacyCreateListingScreenState extends State<LegacyCreateListingScreen> {
  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  var step = 0;
  var category = 'Fournitures';
  var condition = ListingCondition.good;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  bool get _detailsValid => title.text.trim().isNotEmpty;
  bool get _priceValid =>
      (double.tryParse(amount.text.replaceAll(',', '.')) ?? 0) > 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vendre')),
    body: Stepper(
      currentStep: step,
      onStepContinue: () {
        if (step == 0 && !_detailsValid) {
          _showValidation('Ajoute un titre à ton annonce.');
          return;
        }
        if (step == 1 && !_priceValid) {
          _showValidation('Indique un prix supérieur à zéro.');
          return;
        }
        if (step < 2) {
          setState(() => step++);
          return;
        }
        context.read<AppController>().publishListing(
          title: title.text.trim(),
          price: double.parse(amount.text.replaceAll(',', '.')),
          category: category,
          condition: condition,
          description: description.text.trim().isEmpty
              ? 'Annonce ajoutée depuis la démo locale.'
              : description.text.trim(),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Annonce publiée sur ton campus.')),
        );
        setState(() {
          step = 0;
          title.clear();
          description.clear();
          amount.clear();
        });
      },
      onStepCancel: step == 0 ? null : () => setState(() => step--),
      controlsBuilder: (context, details) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Row(
          children: [
            FilledButton(
              onPressed: details.onStepContinue,
              child: Text(step == 2 ? 'Publier' : 'Continuer'),
            ),
            if (step > 0) ...[
              const SizedBox(width: 10),
              TextButton(
                onPressed: details.onStepCancel,
                child: const Text('Retour'),
              ),
            ],
          ],
        ),
      ),
      steps: [
        Step(
          title: const Text('Informations'),
          subtitle: const Text('Titre et description'),
          isActive: step >= 0,
          content: Column(
            children: [
              TextField(
                controller: title,
                maxLength: 70,
                decoration: const InputDecoration(
                  labelText: 'Titre de l’annonce',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'État réel, contenu inclus et lieu de retrait.',
                ),
              ),
            ],
          ),
        ),
        Step(
          title: const Text('Prix et catégorie'),
          subtitle: const Text('Visible avant publication'),
          isActive: step >= 1,
          content: Column(
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Prix (TND)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: MockMarketplaceRepository.categories
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => category = value ?? category),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ListingCondition>(
                initialValue: condition,
                decoration: const InputDecoration(labelText: 'État'),
                items: ListingCondition.values
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(conditionLabel(value)),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => condition = value ?? condition),
              ),
            ],
          ),
        ),
        Step(
          title: const Text('Vérifier et publier'),
          subtitle: const Text('Retrait public à El Manar'),
          isActive: step >= 2,
          content: Text(
            'Ton annonce sera visible sur 9ach! avec un retrait en lieu public sur le campus. Les coordonnées privées ne sont pas affichées.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );

  void _showValidation(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class LegacyStepCreateListingScreen extends StatefulWidget {
  const LegacyStepCreateListingScreen({super.key});

  @override
  State<LegacyStepCreateListingScreen> createState() =>
      _LegacyStepCreateListingScreenState();
}

class _LegacyStepCreateListingScreenState
    extends State<LegacyStepCreateListingScreen> {
  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  int step = 0;
  String category = 'Fournitures';
  ListingCondition condition = ListingCondition.good;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  bool get _detailsValid => title.text.trim().isNotEmpty;
  bool get _priceValid =>
      (double.tryParse(amount.text.replaceAll(',', '.')) ?? 0) > 0;

  void continueFlow() {
    if (step == 0 && !_detailsValid) {
      _showValidation('Ajoute un titre a ton annonce.');
      return;
    }
    if (step == 1 && !_priceValid) {
      _showValidation('Indique un prix superieur a zero.');
      return;
    }
    if (step < 2) {
      setState(() => step++);
      return;
    }
    context.read<AppController>().publishListing(
      title: title.text.trim(),
      price: double.parse(amount.text.replaceAll(',', '.')),
      category: category,
      condition: condition,
      description: description.text.trim().isEmpty
          ? 'Annonce ajoutee depuis la demo locale.'
          : description.text.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Annonce publiee sur ton campus.')),
    );
    setState(() {
      step = 0;
      title.clear();
      description.clear();
      amount.clear();
      category = 'Fournitures';
      condition = ListingCondition.good;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
        children: [
          const Text(
            'VENDRE',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
            ),
          ),
          const SizedBox(height: 28),
          _SellStage(
            number: 1,
            title: 'Informations',
            subtitle: 'Titre et description',
            active: step == 0,
            completed: step > 0,
            showLine: true,
            child: _SellDetailsForm(
              title: title,
              description: description,
              onChanged: () => setState(() {}),
              onContinue: continueFlow,
            ),
          ),
          _SellStage(
            number: 2,
            title: 'Prix et categorie',
            subtitle: 'Visible avant publication',
            active: step == 1,
            completed: step > 1,
            showLine: true,
            child: _SellPriceForm(
              amount: amount,
              category: category,
              condition: condition,
              onCategoryChanged: (value) => setState(() => category = value),
              onConditionChanged: (value) => setState(() => condition = value),
              onAmountChanged: () => setState(() {}),
              onContinue: continueFlow,
              onBack: () => setState(() => step = 0),
            ),
          ),
          _SellStage(
            number: 3,
            title: 'Verifier et publier',
            subtitle: 'Retrait public a El Manar',
            active: step == 2,
            completed: false,
            showLine: false,
            child: _SellReview(
              title: title.text.trim(),
              description: description.text.trim(),
              amount: amount.text.trim(),
              category: category,
              condition: condition,
              onPublish: continueFlow,
              onBack: () => setState(() => step = 1),
            ),
          ),
        ],
      ),
    ),
  );

  void _showValidation(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SellStage extends StatelessWidget {
  const _SellStage({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.completed,
    required this.showLine,
    required this.child,
  });

  final int number;
  final String title;
  final String subtitle;
  final bool active;
  final bool completed;
  final bool showLine;
  final Widget child;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 30,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: active || completed ? AppColors.blue : AppColors.muted,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: completed
                      ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
                      : Text(
                          '$number',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
              if (showLine)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: completed || active
                        ? AppColors.blue.withValues(alpha: .7)
                        : AppColors.muted.withValues(alpha: .28),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: active || completed ? AppColors.ink : AppColors.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: AppColors.muted)),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  child: active
                      ? Padding(padding: const EdgeInsets.only(top: 18), child: child)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _SellDetailsForm extends StatelessWidget {
  const _SellDetailsForm({
    required this.title,
    required this.description,
    required this.onChanged,
    required this.onContinue,
  });

  final TextEditingController title;
  final TextEditingController description;
  final VoidCallback onChanged;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: title,
        maxLength: 70,
        onChanged: (_) => onChanged(),
        decoration: const InputDecoration(
          hintText: 'Titre de l’annonce',
          prefixIcon: Icon(Icons.sell_outlined),
          counterText: '',
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: Text('${title.text.length}/70', style: const TextStyle(color: AppColors.muted)),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: description,
        maxLines: 5,
        maxLength: 500,
        onChanged: (_) => onChanged(),
        decoration: const InputDecoration(
          hintText: 'Decris l’etat, le contenu et le lieu de retrait.',
          alignLabelWithHint: true,
          counterText: '',
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: Text(
          '${description.text.length}/500',
          style: const TextStyle(color: AppColors.muted),
        ),
      ),
      const SizedBox(height: 18),
      _SellPrimaryButton(label: 'CONTINUER', onPressed: onContinue),
    ],
  );
}

class _SellPriceForm extends StatelessWidget {
  const _SellPriceForm({
    required this.amount,
    required this.category,
    required this.condition,
    required this.onCategoryChanged,
    required this.onConditionChanged,
    required this.onAmountChanged,
    required this.onContinue,
    required this.onBack,
  });

  final TextEditingController amount;
  final String category;
  final ListingCondition condition;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<ListingCondition> onConditionChanged;
  final VoidCallback onAmountChanged;
  final VoidCallback onContinue;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: amount,
        onChanged: (_) => onAmountChanged(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          hintText: 'Prix',
          prefixIcon: Icon(Icons.payments_outlined),
          suffixText: 'TND',
        ),
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(
        initialValue: category,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.category_outlined),
          labelText: 'Categorie',
        ),
        items: MockMarketplaceRepository.categories
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) => onCategoryChanged(value ?? category),
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<ListingCondition>(
        initialValue: condition,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.verified_outlined),
          labelText: 'Etat de l’article',
        ),
        items: ListingCondition.values
            .map(
              (value) => DropdownMenuItem(
                value: value,
                child: Text(conditionLabel(value)),
              ),
            )
            .toList(),
        onChanged: (value) => onConditionChanged(value ?? condition),
      ),
      const SizedBox(height: 18),
      _SellPrimaryButton(label: 'CONTINUER', onPressed: onContinue),
      TextButton.icon(
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Retour'),
      ),
    ],
  );
}

class _SellReview extends StatelessWidget {
  const _SellReview({
    required this.title,
    required this.description,
    required this.amount,
    required this.category,
    required this.condition,
    required this.onPublish,
    required this.onBack,
  });

  final String title;
  final String description;
  final String amount;
  final String category;
  final ListingCondition condition;
  final VoidCallback onPublish;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: AppColors.blue.withValues(alpha: .12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('$amount TND', style: const TextStyle(color: AppColors.blueDark, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Text('$category · ${conditionLabel(condition)}', style: const TextStyle(color: AppColors.muted)),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(description, maxLines: 3, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.sky, borderRadius: BorderRadius.circular(18)),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_outlined),
            SizedBox(width: 10),
            Expanded(child: Text('Le retrait se fait dans un lieu public du campus. Tes coordonnees privees restent masquees.')),
          ],
        ),
      ),
      const SizedBox(height: 18),
      _SellPrimaryButton(label: 'PUBLIER L’ANNONCE', onPressed: onPublish),
      TextButton.icon(
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_rounded),
        label: const Text('Modifier'),
      ),
    ],
  );
}

class _SellPrimaryButton extends StatelessWidget {
  const _SellPrimaryButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.neon,
      foregroundColor: AppColors.ink,
      minimumSize: const Size.fromHeight(56),
    ),
    child: Text(label),
  );
}

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const images = [
    'assets/images/algorithmics_notes.png',
    'assets/images/calculator_notebook.png',
    'assets/images/laptop_bundle.png',
    'assets/images/desk_lamp.png',
  ];

  final title = TextEditingController();
  final description = TextEditingController();
  final amount = TextEditingController();
  String category = 'Fournitures';
  ListingCondition condition = ListingCondition.good;
  String image = images.first;
  bool negotiable = true;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    amount.dispose();
    super.dispose();
  }

  bool get canPublish =>
      title.text.trim().isNotEmpty &&
      (double.tryParse(amount.text.replaceAll(',', '.')) ?? 0) > 0;

  void chooseImage() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CHOISIR UNE PHOTO',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text('Choisis une image pour ton annonce.'),
              const SizedBox(height: 18),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, index) => InkWell(
                    onTap: () {
                      setState(() => image = images[index]);
                      Navigator.pop(sheetContext);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Ink(
                      width: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: image == images[index]
                              ? AppColors.blue
                              : Colors.transparent,
                          width: 3,
                        ),
                        image: DecorationImage(
                          image: AssetImage(images[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void publish() {
    if (!canPublish) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoute au moins un titre et un prix.')),
      );
      return;
    }
    context.read<AppController>().publishListing(
      title: title.text.trim(),
      price: double.parse(amount.text.replaceAll(',', '.')),
      category: category,
      condition: condition,
      description: description.text.trim().isEmpty
          ? 'Annonce ajoutee depuis 9ach!'
          : description.text.trim(),
      image: image,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ton annonce est maintenant en ligne.')),
    );
    setState(() {
      title.clear();
      description.clear();
      amount.clear();
      category = 'Fournitures';
      condition = ListingCondition.good;
      image = images.first;
      negotiable = true;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 118),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NOUVELLE ANNONCE',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.8,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Mets ton article en ligne en quelques minutes.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.sky,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.edit_note_rounded, size: 18),
                    SizedBox(width: 5),
                    Text('Brouillon', style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _ComposerPanel(
            title: 'PHOTOS',
            subtitle: 'Une belle photo aide ton annonce a se vendre.',
            child: InkWell(
              onTap: chooseImage,
              borderRadius: BorderRadius.circular(22),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 174,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(image, fit: BoxFit.cover),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          margin: const EdgeInsets.all(12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_a_photo_outlined, size: 18),
                              SizedBox(width: 7),
                              Text(
                                'Modifier',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _ComposerPanel(
            title: 'LES ESSENTIELS',
            child: Column(
              children: [
                TextField(
                  controller: title,
                  onChanged: (_) => setState(() {}),
                  maxLength: 70,
                  decoration: const InputDecoration(
                    hintText: 'Ex. Calculatrice Casio scientifique',
                    labelText: 'Titre de l’annonce',
                    counterText: '',
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${title.text.length}/70',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Categorie', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MockMarketplaceRepository.categories
                      .map(
                        (value) => ChoiceChip(
                          label: Text(value),
                          selected: category == value,
                          onSelected: (_) => setState(() => category = value),
                          selectedColor: AppColors.blue,
                          labelStyle: TextStyle(
                            color: category == value ? Colors.white : AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ComposerPanel(
            title: 'PRIX ET ETAT',
            child: Column(
              children: [
                TextField(
                  controller: amount,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Prix',
                    hintText: '0',
                    suffixText: 'TND',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Etat de l’article', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ListingCondition.values
                      .map(
                        (value) => ChoiceChip(
                          label: Text(conditionLabel(value)),
                          selected: condition == value,
                          onSelected: (_) => setState(() => condition = value),
                          selectedColor: AppColors.blue,
                          labelStyle: TextStyle(
                            color: condition == value ? Colors.white : AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Prix negociable',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text('Les acheteurs peuvent faire une offre.'),
                    value: negotiable,
                    activeTrackColor: AppColors.blue,
                    onChanged: (value) => setState(() => negotiable = value),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _ComposerPanel(
            title: 'DESCRIPTION',
            child: Column(
              children: [
                TextField(
                  controller: description,
                  onChanged: (_) => setState(() {}),
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    hintText: 'Decris l’etat, les details inclus et ce que l’acheteur doit savoir.',
                    alignLabelWithHint: true,
                    counterText: '',
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${description.text.length}/500',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sky,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined, color: AppColors.blueDark),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Retrait a El Manar', style: TextStyle(fontWeight: FontWeight.w900)),
                      SizedBox(height: 3),
                      Text('Choisis un lieu public du campus pour echanger en securite.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: canPublish ? publish : null,
            icon: const Icon(Icons.publish_rounded),
            label: const Text('PUBLIER MON ANNONCE'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.neon,
              foregroundColor: AppColors.ink,
              minimumSize: const Size.fromHeight(58),
              disabledBackgroundColor: AppColors.muted.withValues(alpha: .16),
              disabledForegroundColor: AppColors.muted,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tu pourras modifier ou retirer ton annonce depuis ton profil.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _ComposerPanel extends StatelessWidget {
  const _ComposerPanel({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppColors.blue.withValues(alpha: .08),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ],
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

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
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: .54,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemBuilder: (_, i) => ListingCard(item: items[i], showHero: false),
      ),
    );
  }
}

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final chats = MockMarketplaceRepository.conversations();
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: ListView(
        children: chats
            .map(
              (x) => ListTile(
                leading: Avatar(user: x.person),
                title: Text(x.person.name),
                subtitle: Text(x.lastMessage),
                trailing: Text(x.time),
                onTap: () => go(context, ChatScreen(item: x.listing)),
              ),
            )
            .toList(),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.item});
  final Listing item;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final messages = app.messages;
    final matchingOffers = app.offers
        .where((item) => item.listingId == widget.item.id)
        .toList();
    final offer = matchingOffers.isEmpty ? null : matchingOffers.first;
    return Scaffold(
      appBar: AppBar(title: Text(widget.item.seller.name)),
      body: Column(
        children: [
          ListTile(
            title: Text(widget.item.title),
            trailing: Text(price(widget.item.price)),
          ),
          if (offer != null)
            _OfferConversationCard(offer: offer, listing: widget.item),
          Expanded(
            child: ListView(
              children: messages
                  .map(
                    (m) => Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(m),
                    ),
                  )
                  .toList(),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  decoration: const InputDecoration(
                    hintText: 'Écrire un message…',
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  context.read<AppController>().sendMessage(input.text);
                  input.clear();
                },
                icon: const Icon(Icons.send),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children:
                    [
                          'Toujours disponible ?',
                          'Le prix est négociable ?',
                          'On peut se retrouver sur le campus ?',
                        ]
                        .map(
                          (reply) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              label: Text(reply),
                              onPressed: () => app.sendMessage(reply),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }
}

class _OfferConversationCard extends StatelessWidget {
  const _OfferConversationCard({required this.offer, required this.listing});
  final Offer offer;
  final Listing listing;
  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    final label = switch (offer.status) {
      OfferStatus.sent => 'Offre envoyée',
      OfferStatus.countered => 'Contre-offre reçue',
      OfferStatus.accepted => 'Réservé · retrait à confirmer',
      OfferStatus.rejected => 'Offre refusée',
      OfferStatus.withdrawn => 'Offre retirée',
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('${price(offer.amount)} · ${listing.location}'),
            if (offer.status == OfferStatus.sent)
              TextButton.icon(
                onPressed: () {
                  app.counterOffer(
                    offer.id,
                    (listing.price * .95).roundToDouble(),
                  );
                },
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Simuler une contre-offre vendeur'),
              ),
            if (offer.status == OfferStatus.countered)
              FilledButton(
                onPressed: () => app.acceptCounterOffer(offer.id),
                child: const Text('Accepter la contre-offre'),
              ),
            if (offer.status == OfferStatus.accepted)
              FilledButton.tonal(
                onPressed: () => app.confirmPickup(listing.id),
                child: const Text('Confirmer le retrait'),
              ),
            if (listing.status == ListingStatus.sold)
              TextButton(
                onPressed: () => go(context, ReviewScreen(listing: listing)),
                child: const Text('Laisser un avis'),
              ),
          ],
        ),
      ),
    );
  }
}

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

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => const FormPage(
    title: 'Modifier mon profil',
    fields: [
      'Nom',
      'Établissement',
      'Filière',
      'Téléphone',
      'Localisation',
      'Mot de passe',
    ],
  );
}

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.listing});
  final Listing listing;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  var rating = 5;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Laisser un avis')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Comment s’est passé le retrait avec ${widget.listing.seller.name} ?',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            segments: List.generate(
              5,
              (index) => ButtonSegment(
                value: index + 1,
                label: Text('${index + 1} ★'),
              ),
            ),
            selected: {rating},
            onSelectionChanged: (value) =>
                setState(() => rating = value.single),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: comment,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Commentaire',
              hintText: 'Décris le retrait et l’état réel de l’article.',
            ),
          ),
          const Spacer(),
          FilledButton(
            onPressed: () {
              final saved = context.read<AppController>().leaveReview(
                listingId: widget.listing.id,
                rating: rating,
                comment: comment.text,
              );
              if (saved) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Merci pour ton avis.')),
                );
              }
            },
            child: const Text('Publier l’avis'),
          ),
        ],
      ),
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          SwitchListTile(
            value: app.themeMode == ThemeMode.dark,
            onChanged: app.toggleTheme,
            title: const Text('Mode sombre'),
          ),
          SwitchListTile(
            value: true,
            onChanged: (_) {},
            title: const Text('Notifications'),
          ),
          ListTile(
            title: const Text('Supprimer mon compte'),
            leading: const Icon(Icons.delete_outline),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: app.markNotificationsRead,
            child: const Text('Tout lire'),
          ),
        ],
      ),
      body: app.notifications.isEmpty
          ? const Center(child: Text('Aucune notification pour le moment.'))
          : ListView.separated(
              itemCount: app.notifications.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final notification = app.notifications[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: notification.read
                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                        : AppColors.sky,
                    child: Icon(
                      notification.listingId == null
                          ? Icons.notifications_outlined
                          : Icons.handshake_outlined,
                    ),
                  ),
                  title: Text(notification.title),
                  subtitle: Text(notification.body),
                  onTap: notification.listingId == null
                      ? null
                      : () {
                          final listing = app.listingById(
                            notification.listingId!,
                          );
                          if (listing != null) {
                            go(context, DetailScreen(item: listing));
                          }
                        },
                );
              },
            ),
    );
  }
}

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});
  @override
  Widget build(BuildContext context) => const InfoPage(
    title: 'Signaler une annonce',
    body: 'Choisis un motif : contenu inapproprié, prix trompeur ou arnaque présumée.',
  );
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) => const InfoPage(
    title: 'Modération',
    body: 'Signalements en attente\nUtilisateurs signalés\nGestion des catégories',
  );
}

class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.title, required this.fields});
  final String title;
  final List<String> fields;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 20),
        ...fields.map(
          (x) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextField(
              obscureText: x == 'Mot de passe',
              decoration: InputDecoration(labelText: x),
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Enregistrer'),
        ),
      ],
    ),
  );
}

class InfoPage extends StatelessWidget {
  const InfoPage({
    super.key,
    required this.title,
    required this.body,
    this.image,
    this.actions = const [],
  });
  final String title, body;
  final String? image;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (image != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(image!, height: 280, fit: BoxFit.cover),
          ),
        if (image != null) const SizedBox(height: 20),
        Text(body, style: const TextStyle(fontSize: 17, height: 1.5)),
        const SizedBox(height: 20),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    ),
  );
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.user});
  final UserProfile user;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    backgroundColor: AppColors.sky,
    child: Text(
      user.initials,
      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900),
    ),
  );
}

class ReferenceOnboardingScreen extends StatefulWidget {
  const ReferenceOnboardingScreen({super.key});

  @override
  State<ReferenceOnboardingScreen> createState() =>
      _ReferenceOnboardingScreenState();
}

class _ReferenceOnboardingScreenState extends State<ReferenceOnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final movement = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
    return Scaffold(
      backgroundColor: AppColors.blue,
      body: SafeArea(
        child: Stack(
          children: [
          Positioned(
            right: -84,
            bottom: 74,
            child: ScaleTransition(
              scale: reduceMotion
                  ? const AlwaysStoppedAnimation(1)
                  : Tween<double>(begin: .82, end: 1).animate(movement),
              child: Opacity(
                opacity: .28,
                child: Image.asset(
                  'assets/images/laptop_bundle.png',
                  width: 380,
                  height: 380,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: reduceMotion
                ? const AlwaysStoppedAnimation(1)
                : movement,
            child: SlideTransition(
              position: reduceMotion
                  ? const AlwaysStoppedAnimation(Offset.zero)
                  : Tween<Offset>(
                      begin: const Offset(0, .08),
                      end: Offset.zero,
                    ).animate(movement),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _continue(context),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Text('Passer'),
                  ),
                ),
                const Spacer(),
                const Text(
                  'TROUVE LES\nMEILLEURES\nAFFAIRES PRES\nDE TOI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    height: .98,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.5,
                  ),
                ),
                const SizedBox(height: 18),
                const SizedBox(
                  width: 270,
                  child: Text(
                    'Une marketplace campus simple, rapide et pensee pour les etudiants.',
                    style: TextStyle(color: Colors.white, height: 1.45),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => _continue(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.neon,
                    foregroundColor: AppColors.ink,
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text('COMMENCER'),
                ),
                  ],
                ),
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  void _continue(BuildContext context) {
    context.read<AppController>().finishOnboarding();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ReferenceLoginScreen()),
    );
  }
}

class ReferenceLoginScreen extends StatelessWidget {
  const ReferenceLoginScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 34, 24, 42),
            decoration: const BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '9ach!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 38),
                Text(
                  'BON RETOUR\nSUR LE CAMPUS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 31,
                    height: .98,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Tes meilleures affaires sont juste ici.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TextField(
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'E-mail universitaire',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => go(context, const ResetScreen()),
                      child: const Text('Mot de passe oublie ?'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MarketplaceShell()),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.neon,
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size.fromHeight(58),
                    ),
                    child: const Text('SE CONNECTER'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => go(context, const RegisterScreen()),
                    child: const Text('CREER MON COMPTE'),
                  ),
                  const Spacer(),
                  const Center(
                    child: Text(
                      'Achete. Vends. Echange. Entre etudiants.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class ReferenceHomeScreen extends StatefulWidget {
  const ReferenceHomeScreen({super.key, required this.onSearch});
  final VoidCallback onSearch;

  @override
  State<ReferenceHomeScreen> createState() => _ReferenceHomeScreenState();
}

class _ReferenceHomeScreenState extends State<ReferenceHomeScreen> {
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
    final people = [
      MockMarketplaceRepository.me,
      MockMarketplaceRepository.hana,
      MockMarketplaceRepository.adem,
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 104),
        children: [
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                    children: [
                      TextSpan(text: 'SALUT YASSINE! '),
                      TextSpan(text: '👋'),
                    ],
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Notifications',
                onPressed: () => go(context, const NotificationsScreen()),
                icon: const Icon(Icons.notifications_none),
              ),
              const SizedBox(width: 8),
              const Avatar(user: MockMarketplaceRepository.me),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Explore les meilleures affaires de ton campus.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 22),
          const Text(
            'COMMUNAUTE CAMPUS',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(width: 16),
              itemBuilder: (_, index) => _CampusPerson(user: people[index]),
            ),
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: widget.onSearch,
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.blue.withValues(alpha: .14),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.search),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Rechercher un article, vendeur ou marque'),
                  ),
                  Icon(Icons.tune_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'A decouvrir pres de toi',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                ),
              ),
              TextButton(
                onPressed: widget.onSearch,
                child: const Text('Tout voir'),
              ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['Tout', ...MockMarketplaceRepository.categories].map((
                category,
              ) {
                final selected = category == selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => selectedCategory = category),
                    selectedColor: AppColors.ink,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (listings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text('Aucune annonce dans cette categorie.'),
              ),
            )
          else
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: GridView.builder(
                key: ValueKey(selectedCategory),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: listings.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: .60,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                ),
                itemBuilder: (_, index) =>
                    ReferenceListingCard(item: listings[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _CampusPerson extends StatelessWidget {
  const _CampusPerson({required this.user});
  final UserProfile user;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 58,
    child: Column(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.sky,
          child: Text(
            user.initials,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          user.name.split(' ').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class ReferenceListingCard extends StatelessWidget {
  const ReferenceListingCard({super.key, required this.item});
  final Listing item;

  @override
  Widget build(BuildContext context) {
    final favorite = context.watch<AppController>().favorites.contains(item.id);
    return InkWell(
      onTap: () {
        context.read<AppController>().recordListingView(item.id);
        go(context, ReferenceDetailScreen(item: item));
      },
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Hero(
                    tag: 'reference-${item.id}',
                    child: Image.asset(
                      item.image,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filled(
                    onPressed: () =>
                        context.read<AppController>().toggleFavorite(item.id),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: favorite ? Colors.red : AppColors.ink,
                    ),
                    icon: Icon(
                      favorite ? Icons.favorite : Icons.favorite_border,
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.neon,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      price(item.price),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          Text(
            '${item.location}  ·  ${conditionLabel(item.condition)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class ReferenceDetailScreen extends StatelessWidget {
  const ReferenceDetailScreen({super.key, required this.item});
  final Listing item;

  @override
  Widget build(BuildContext context) {
    final listing = context.watch<AppController>().listingById(item.id) ?? item;
    final mine = listing.seller.id == MockMarketplaceRepository.me.id;
    return Scaffold(
      backgroundColor: AppColors.blue,
      appBar: AppBar(
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        title: const Text(
          'DETAILS DU PRODUIT',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Signaler',
            onPressed: () => go(context, const ReportScreen()),
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Hero(
                  tag: 'reference-${listing.id}',
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(30),
                    ),
                    child: AspectRatio(
                      aspectRatio: 1.12,
                      child: Image.asset(listing.image, fit: BoxFit.cover),
                    ),
                  ),
                ),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              listing.location,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ),
                          Text(
                            price(listing.price),
                            style: const TextStyle(
                              color: AppColors.blueDark,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        listing.title.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 19),
                          const SizedBox(width: 4),
                          Text(
                            '${listing.seller.rating}  |  ${listing.seller.reviewCount} avis',
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.sky,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Avatar(user: listing.seller),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${listing.seller.name}\n${listing.seller.school}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.verified_rounded,
                              color: AppColors.blue,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'DESCRIPTION',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        listing.description,
                        style: const TextStyle(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => go(context, ChatScreen(item: listing)),
                    child: const Text('CONTACTER'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: !listing.isAvailable || mine
                        ? null
                        : () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => OfferSheet(listing: listing),
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.neon,
                      foregroundColor: AppColors.ink,
                    ),
                    child: Text(mine ? 'MON ARTICLE' : 'FAIRE UNE OFFRE'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

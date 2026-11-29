import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'data/mock_marketplace_repository.dart';
import 'models/marketplace_models.dart';
import 'services/recommendation_service.dart';
import 'state/app_controller.dart';

// THESIS: a clear campus marketplace that feels like a lively product shelf,
// not a dense dashboard. OWN-WORLD: warm paper, sharp black type, white
// product surfaces, and one orange action color. STORY: students scan nearby
// items and open a product with visual continuity. FIRST VIEWPORT: a compact
// brand header, campus context, an orange
// discovery prompt, and image-led product cards. FORM: a restrained mobile
// commerce layout; motion is reserved for onboarding, tab selection, and
// product continuity.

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
      home: app.onboardingDone ? const LoginScreen() : const OnboardingScreen(),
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
          style: TextStyle(color: AppColors.orange),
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
      HomeScreen(onSearch: () => setState(() => tab = 1)),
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
                color: AppColors.orange,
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
                      color: favored ? AppColors.orange : null,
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

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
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
                color: listing.isAvailable
                    ? AppColors.orangeSoft
                    : Colors.black87,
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

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});
  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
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
                        : AppColors.orangeSoft,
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
    backgroundColor: AppColors.orangeSoft,
    child: Text(
      user.initials,
      style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900),
    ),
  );
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/profile.dart';
import 'package:nineach/features/profile/widgets/profile_cards.dart';
import 'package:nineach/features/profile/widgets/profile_header.dart';
import 'package:nineach/features/profile/widgets/profile_listings.dart';
import 'package:nineach/features/profile/widgets/profile_components.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// Everything the profile layout needs, already loaded by [ProfilePage].
class ProfileViewData {
  const ProfileViewData({
    required this.user,
    required this.details,
    required this.mine,
    required this.listings,
    required this.listingsLoading,
    required this.reviews,
    required this.reviewsLoading,
    required this.savedSearchCount,
    required this.favoriteCount,
  });

  final UserProfile user;
  final ProfileDetails details;
  final bool mine;
  final List<Listing> listings;
  final bool listingsLoading;
  final List<ProfileReview> reviews;
  final bool reviewsLoading;
  final int savedSearchCount;
  final int favoriteCount;

  int get activeListingCount => listings.where((l) => l.isAvailable).length;

  /// Sales completed by this member.
  int get transactionCount =>
      listings.where((l) => l.status == ListingStatus.sold).length;

  String? listingTitle(String? id) {
    if (id == null) return null;
    for (final listing in listings) {
      if (listing.id == id) return listing.title;
    }
    return null;
  }
}

/// Navigation and side effects, supplied by [ProfilePage] so the layout stays
/// free of business logic.
class ProfileActions {
  const ProfileActions({
    required this.onBack,
    required this.onSettings,
    required this.onEditProfile,
    required this.onContact,
    required this.onShare,
    required this.onMore,
    required this.onMyListings,
    required this.onReceivedOffers,
    required this.onSavedSearches,
    required this.onFavorites,
    required this.onPublish,
  });

  final VoidCallback? onBack;
  final VoidCallback onSettings;
  final VoidCallback onEditProfile;
  final VoidCallback onContact;
  final VoidCallback onShare;
  final VoidCallback onMore;
  final VoidCallback onMyListings;
  final VoidCallback onReceivedOffers;
  final VoidCallback onSavedSearches;
  final VoidCallback onFavorites;
  final VoidCallback onPublish;
}

enum _Sort { recent, priceAsc, priceDesc }

const _sortLabels = {
  _Sort.recent: 'Plus récentes',
  _Sort.priceAsc: 'Prix croissant',
  _Sort.priceDesc: 'Prix décroissant',
};

const _tabLabels = ['Aperçu', 'Annonces', 'Avis', 'À propos'];

class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.data, required this.actions});

  final ProfileViewData data;
  final ProfileActions actions;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView>
    with SingleTickerProviderStateMixin {
  TabController? _tabs;
  ProfileListingFilter _filter = ProfileListingFilter.available;
  _Sort _sort = _Sort.recent;
  final _search = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final duration = ProfileStyle.motion(context, 220);
    if (_tabs?.animationDuration != duration) {
      final index = _tabs?.index ?? 0;
      _tabs?.dispose();
      _tabs = TabController(
        length: _tabLabels.length,
        vsync: this,
        initialIndex: index,
        animationDuration: duration,
      )..addListener(_onTab);
    }
  }

  void _onTab() {
    if (!_tabs!.indexIsChanging) setState(() {});
  }

  void _openTab(int index) {
    _tabs!.animateTo(index);
    setState(() {});
  }

  @override
  void dispose() {
    _tabs?.dispose();
    _search.dispose();
    super.dispose();
  }

  ProfileViewData get data => widget.data;
  ProfileActions get actions => widget.actions;

  List<Listing> _filtered({bool applySearch = false}) {
    final query = applySearch ? _search.text.trim().toLowerCase() : '';
    final items = data.listings
        .where((listing) => data.mine || listing.status != ListingStatus.draft)
        .where((listing) => matchesProfileFilter(listing, _filter))
        .where(
          (listing) =>
              query.isEmpty || listing.title.toLowerCase().contains(query),
        )
        .toList();
    switch (_sort) {
      case _Sort.recent:
        break; // Sources already arrive newest first.
      case _Sort.priceAsc:
        items.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.priceDesc:
        items.sort((a, b) => b.price.compareTo(a.price));
    }
    return items;
  }

  void _setFilter(ProfileListingFilter filter) {
    if (filter != _filter) setState(() => _filter = filter);
  }

  Future<void> _chooseSort() async {
    final choice = await showProfileSheet<_Sort>(
      context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Trier les annonces', style: ProfileStyle.cardTitle),
            ),
            for (final sort in _Sort.values)
              ProfileSheetAction(
                icon: switch (sort) {
                  _Sort.recent => Icons.schedule_rounded,
                  _Sort.priceAsc => Icons.trending_up_rounded,
                  _Sort.priceDesc => Icons.trending_down_rounded,
                },
                label: _sortLabels[sort]!,
                selected: sort == _sort,
                onTap: () => Navigator.pop(sheetContext, sort),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice != null && mounted) setState(() => _sort = choice);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final tab = _tabs!.index;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // No pull-to-refresh: the profile listens to Firestore live.
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: ProfileHeader(
                    user: data.user,
                    details: data.details,
                    mine: data.mine,
                    onBack: actions.onBack,
                    onTopAction: data.mine
                        ? actions.onSettings
                        : actions.onMore,
                    onPrimary: data.mine
                        ? actions.onEditProfile
                        : actions.onContact,
                    onShare: actions.onShare,
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(height: math.max(0, 16 - topInset)),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    topInset: topInset,
                    tabBar: _buildTabBar(),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    ProfileStyle.pagePadding,
                    16,
                    ProfileStyle.pagePadding,
                    0,
                  ),
                  sliver: switch (tab) {
                    0 => _overview(),
                    1 => _listingsTab(),
                    2 => _reviewsTab(),
                    _ => _aboutTab(),
                  },
                ),
                SliverToBoxAdapter(child: SizedBox(height: bottomInset + 28)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TabBar _buildTabBar() => TabBar(
    controller: _tabs,
    isScrollable: true,
    tabAlignment: TabAlignment.start,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    labelPadding: const EdgeInsets.symmetric(horizontal: 12),
    indicatorSize: TabBarIndicatorSize.label,
    indicator: const UnderlineTabIndicator(
      borderSide: BorderSide(width: 3, color: AppColors.accent),
      borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
    ),
    labelColor: AppColors.accent,
    unselectedLabelColor: AppColors.muted,
    labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    unselectedLabelStyle: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    dividerColor: AppColors.line,
    dividerHeight: 1,
    overlayColor: WidgetStatePropertyAll(
      AppColors.accent.withValues(alpha: .06),
    ),
    onTap: (_) => setState(() {}),
    tabs: [for (final label in _tabLabels) Tab(height: 47, text: label)],
  );

  // ---------------------------------------------------------------- Aperçu

  List<ProfileInfoRow> _aboutRows() {
    final user = data.user;
    return [
      if (user.field.isNotEmpty)
        ProfileInfoRow(Icons.menu_book_outlined, 'Étudie en ${user.field}'),
      if (user.school.isNotEmpty)
        ProfileInfoRow(Icons.school_outlined, user.school),
      if (data.details.studyLevel != null)
        ProfileInfoRow(Icons.stairs_outlined, data.details.studyLevel!),
      if (user.location.isNotEmpty)
        ProfileInfoRow(Icons.place_outlined, 'Habite à ${user.location}'),
      if (data.details.memberSince != null)
        ProfileInfoRow(
          Icons.calendar_today_outlined,
          'Membre depuis ${monthYear(data.details.memberSince!)}',
        ),
    ];
  }

  Widget? _editInfoButton() => data.mine
      ? SizedBox(
          width: double.infinity,
          child: ProfileButton(
            label: 'Modifier les informations',
            kind: ProfileButtonKind.outlined,
            onPressed: actions.onEditProfile,
          ),
        )
      : null;

  List<ProfileStat> _stats() {
    final user = data.user;
    final rated = user.reviewCount > 0;
    return [
      ProfileStat('${data.activeListingCount}', 'Annonces'),
      ProfileStat('${data.transactionCount}', 'Transactions'),
      ProfileStat(
        rated ? frenchRating(user.rating) : '—',
        'Note',
        semantics: rated
            ? 'Note : ${frenchRating(user.rating)} sur 5, '
                  '${user.reviewCount} avis'
            : 'Pas encore de note',
      ),
    ];
  }

  Widget _chips({required bool tab}) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final filter in profileFilters(mine: data.mine)) ...[
          if (filter != ProfileListingFilter.available)
            const SizedBox(width: 8),
          ProfileFilterChip(
            label: profileFilterLabel(filter, tab: tab, mine: data.mine),
            selected: filter == _filter,
            onTap: () => _setFilter(filter),
          ),
        ],
      ],
    ),
  );

  Widget _listingsEmpty({bool searching = false}) {
    if (searching) {
      return const ProfileEmptyState(
        icon: Icons.search_off_rounded,
        message: 'Aucune annonce ne correspond à ta recherche.',
      );
    }
    final (message, action) = switch (_filter) {
      ProfileListingFilter.available =>
        data.mine
            ? ('Vous n’avez aucune annonce disponible.', 'Publier une annonce')
            : ('Aucune annonce disponible.', null),
      ProfileListingFilter.sold => ('Aucune annonce vendue.', null),
      ProfileListingFilter.drafts => ('Aucun brouillon.', null),
    };
    return ProfileEmptyState(
      icon: Icons.inventory_2_outlined,
      message: message,
      action: action,
      onAction: actions.onPublish,
    );
  }

  Widget _reviewsEmpty() => const ProfileEmptyState(
    icon: Icons.rate_review_outlined,
    message: 'Aucun avis pour le moment.',
  );

  Widget _overview() {
    final preview = _filtered().take(4).toList();
    final reviews = data.reviews.take(2).toList();
    return SliverList.list(
      children: [
        ProfileInfoCard(
          title: 'À propos',
          rows: _aboutRows(),
          footer: _editInfoButton(),
        ),
        const SizedBox(height: 12),
        ProfileStatsCard(stats: _stats()),
        if (data.mine) ...[
          const SizedBox(height: 16),
          const ProfileSectionHeader(title: 'Raccourcis'),
          ProfileShortcutGrid(
            items: [
              ProfileShortcut(
                icon: Icons.inventory_2_outlined,
                label: 'Mes annonces',
                count: data.listingsLoading ? null : data.listings.length,
                onTap: actions.onMyListings,
              ),
              ProfileShortcut(
                icon: Icons.handshake_outlined,
                label: 'Offres reçues',
                onTap: actions.onReceivedOffers,
              ),
              ProfileShortcut(
                icon: Icons.bookmark_outline_rounded,
                label: 'Recherches',
                count: data.savedSearchCount,
                onTap: actions.onSavedSearches,
              ),
              ProfileShortcut(
                icon: Icons.favorite_border_rounded,
                label: 'Favoris',
                count: data.favoriteCount,
                onTap: actions.onFavorites,
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        ProfileSectionHeader(
          title: 'Annonces de ${firstName(data.user.name)}',
          action: 'Voir tout',
          onAction: () => _openTab(1),
        ),
        _chips(tab: false),
        const SizedBox(height: 8),
        if (data.listingsLoading)
          const ProfileListingGrid(
            listings: [],
            mine: false,
            loading: true,
            skeletons: 2,
          )
        else if (preview.isEmpty)
          _listingsEmpty()
        else
          ProfileListingGrid(listings: preview, mine: data.mine),
        const SizedBox(height: 16),
        ProfileSectionHeader(
          title: 'Avis récents',
          action: data.reviews.isEmpty
              ? null
              : 'Voir les ${data.reviews.length} avis',
          onAction: () => _openTab(2),
        ),
        if (data.reviewsLoading)
          const ReviewCardSkeleton()
        else if (reviews.isEmpty)
          _reviewsEmpty()
        else
          for (var i = 0; i < reviews.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            ProfileReviewCard(
              review: reviews[i],
              listingTitle: data.listingTitle(reviews[i].listingId),
            ),
          ],
      ],
    );
  }

  // -------------------------------------------------------------- Annonces

  Widget _listingsTab() {
    final searching = _search.text.trim().isNotEmpty;
    final items = _filtered(applySearch: true);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14, color: AppColors.ink),
                decoration: InputDecoration(
                  hintText: 'Rechercher dans les annonces',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: searching
                      ? IconButton(
                          tooltip: 'Effacer',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () => setState(_search.clear),
                        )
                      : null,
                  constraints: const BoxConstraints(minHeight: 44),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.accent,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: _chips(tab: true)),
                  const SizedBox(width: 8),
                  ProfileSquareButton(
                    icon: Icons.swap_vert_rounded,
                    tooltip: 'Trier : ${_sortLabels[_sort]}',
                    onPressed: _chooseSort,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!data.listingsLoading && items.isEmpty)
                _listingsEmpty(searching: searching),
            ],
          ),
        ),
        if (data.listingsLoading || items.isNotEmpty)
          ProfileListingSliverGrid(
            listings: items,
            mine: data.mine,
            loading: data.listingsLoading,
          ),
      ],
    );
  }

  // ------------------------------------------------------------------ Avis

  Widget _reviewsTab() {
    if (data.reviewsLoading) {
      return SliverList.list(
        children: const [
          ReviewCardSkeleton(),
          SizedBox(height: 12),
          ReviewCardSkeleton(),
        ],
      );
    }
    final reviews = data.reviews;
    if (reviews.isEmpty) return SliverToBoxAdapter(child: _reviewsEmpty());
    final distribution = List.filled(5, 0);
    for (final review in reviews) {
      if (review.rating >= 1) distribution[review.rating - 1]++;
    }
    final rated = reviews.where((review) => review.rating >= 1).toList();
    final average = rated.isEmpty
        ? 0.0
        : rated.fold<int>(0, (sum, review) => sum + review.rating) /
              rated.length;
    return SliverList.separated(
      itemCount: reviews.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => index == 0
          ? ProfileRatingSummary(
              average: average,
              count: reviews.length,
              distribution: distribution,
            )
          : ProfileReviewCard(
              review: reviews[index - 1],
              listingTitle: data.listingTitle(reviews[index - 1].listingId),
            ),
    );
  }

  // -------------------------------------------------------------- À propos

  Future<void> _copyPhone(String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (!mounted) return;
    showActionFeedback(
      context,
      message: 'Numéro copié.',
      tone: ActionFeedbackTone.success,
    );
  }

  Widget _aboutTab() {
    final user = data.user;
    final bio = data.details.bio;
    return SliverList.list(
      children: [
        if (bio != null) ...[
          ProfileInfoCard(
            title: 'Présentation',
            rows: [ProfileInfoRow(Icons.notes_rounded, bio)],
          ),
          const SizedBox(height: 12),
        ],
        ProfileInfoCard(
          title: 'Études',
          rows: [
            if (user.field.isNotEmpty)
              ProfileInfoRow(
                Icons.menu_book_outlined,
                user.field,
                label: 'Filière',
              ),
            if (user.school.isNotEmpty)
              ProfileInfoRow(
                Icons.school_outlined,
                user.school,
                label: 'Établissement',
              ),
            if (data.details.studyLevel != null)
              ProfileInfoRow(
                Icons.stairs_outlined,
                data.details.studyLevel!,
                label: 'Niveau',
              ),
          ],
        ),
        const SizedBox(height: 12),
        ProfileInfoCard(
          title: 'Contact et localisation',
          rows: [
            if (user.phone.isNotEmpty)
              ProfileInfoRow(
                Icons.phone_outlined,
                user.phone,
                label: 'Téléphone',
                actionIcon: Icons.copy_rounded,
                actionTooltip: 'Copier le numéro',
                onAction: () => _copyPhone(user.phone),
              ),
            ProfileInfoRow(
              Icons.place_outlined,
              user.location.isEmpty ? 'Non renseignée' : user.location,
              label: 'Localisation générale',
            ),
          ],
        ),
        const SizedBox(height: 12),
        ProfileInfoCard(
          title: 'Sur 9ach!',
          rows: [
            if (data.details.memberSince != null)
              ProfileInfoRow(
                Icons.calendar_today_outlined,
                monthYear(data.details.memberSince!),
                label: 'Membre depuis',
              ),
            ProfileInfoRow(
              Icons.storefront_outlined,
              '${data.activeListingCount}',
              label: 'Annonces disponibles',
            ),
            ProfileInfoRow(
              Icons.star_outline_rounded,
              user.reviewCount > 0
                  ? '${frenchRating(user.rating)} sur 5 · ${user.reviewCount} avis'
                  : 'Pas encore d’avis',
              label: 'Note',
            ),
          ],
          footer: _editInfoButton(),
        ),
      ],
    );
  }
}

/// Sticky tab bar. Its top band (the status-bar height) is transparent while
/// the bar scrolls in place and turns white once pinned under the status bar.
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate({required this.topInset, required this.tabBar});

  final double topInset;
  final TabBar tabBar;

  @override
  double get minExtent => topInset + 48;

  @override
  double get maxExtent => topInset + 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final pinned = shrinkOffset > 0;
    final bar = Column(
      children: [
        AnimatedContainer(
          duration: ProfileStyle.motion(context, 150),
          height: topInset,
          color: pinned ? AppColors.surface : Colors.transparent,
        ),
        Container(
          height: 48,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: AppColors.surface,
            boxShadow: pinned
                ? const [
                    BoxShadow(
                      color: Color(0x0F0B1A14),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: tabBar,
        ),
      ],
    );
    return pinned
        ? AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: bar,
          )
        : bar;
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) => true;
}

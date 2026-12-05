import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/listing/listing_detail_screen.dart';
import 'package:nineach/features/profile/widgets/profile_ui.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/press_scale.dart';
import 'package:nineach/state/app_controller.dart';

/// Status filter shared by the overview preview and the Annonces tab.
enum ProfileListingFilter { available, sold, drafts }

String profileFilterLabel(
  ProfileListingFilter filter, {
  required bool tab,
  required bool mine,
}) => switch (filter) {
  ProfileListingFilter.available => tab && mine ? 'Actives' : 'Disponibles',
  ProfileListingFilter.sold => 'Vendues',
  ProfileListingFilter.drafts => 'Brouillons',
};

List<ProfileListingFilter> profileFilters({required bool mine}) => [
  ProfileListingFilter.available,
  ProfileListingFilter.sold,
  if (mine) ProfileListingFilter.drafts,
];

bool matchesProfileFilter(Listing listing, ProfileListingFilter filter) =>
    switch (filter) {
      // Reserved items are still in progress, so they stay with the active
      // ones (flagged with a badge) rather than disappearing.
      ProfileListingFilter.available =>
        listing.status == ListingStatus.active ||
            listing.status == ListingStatus.reserved,
      ProfileListingFilter.sold => listing.status == ListingStatus.sold,
      ProfileListingFilter.drafts => listing.status == ListingStatus.draft,
    };

/// Grid geometry for a phone: two columns above 340px, else one list column.
class ProfileGridMetrics {
  ProfileGridMetrics(BuildContext context, double width)
    : columns = width < 340 ? 1 : 2,
      _textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3),
      _width = width;

  static const gap = 12.0;
  static const padding = 9.0;

  final int columns;
  final double _textScale;
  final double _width;

  bool get list => columns == 1;

  double get cardWidth => (_width - gap * (columns - 1)) / columns;

  /// Height of the text block under the image (title ×2, price, caption).
  double get _textBlock => 96 * _textScale;

  double get extent => list
      ? (80 * _textScale).clamp(96, 120) + padding * 2
      : cardWidth + _textBlock;
}

class ProfileListingCard extends StatelessWidget {
  const ProfileListingCard({
    super.key,
    required this.listing,
    required this.mine,
    this.list = false,
  });

  final Listing listing;
  final bool mine;
  final bool list;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final favorite = app.favorites.contains(listing.id);
    final showFavorite = !mine && listing.isAvailable;
    final badge = _statusBadge(listing.status);
    final caption =
        '${conditionLabel(listing.condition)} · ${listing.location}';

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: ColoredBox(
        color: AppColors.tileFor(listing.id),
        child: _ListingImage(path: listing.image),
      ),
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          listing.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          price(listing.price),
          maxLines: 1,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ProfileStyle.meta,
        ),
      ],
    );

    return PressScale(
      scale: .98,
      child: Semantics(
        button: true,
        label:
            '${listing.title}, ${price(listing.price)}'
            '${badge == null ? '' : ', ${badge.$1}'}',
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: ProfileStyle.cardShadow,
          ),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                app.recordListingView(listing.id);
                go(context, ListingDetailScreen(item: listing));
              },
              child: Padding(
                padding: const EdgeInsets.all(ProfileGridMetrics.padding),
                child: ExcludeSemantics(
                  child: list
                      ? Row(
                          children: [
                            SizedBox.square(
                              dimension: 96,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  image,
                                  if (badge != null)
                                    Positioned(
                                      left: 6,
                                      top: 6,
                                      child: _StatusPill(badge: badge),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: text),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  image,
                                  if (badge != null)
                                    Positioned(
                                      left: 6,
                                      top: 6,
                                      child: _StatusPill(badge: badge),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            text,
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    ).withFavorite(
      show: showFavorite,
      active: favorite,
      onTap: () => app.toggleFavorite(listing.id),
    );
  }
}

extension on Widget {
  /// Places the favourite control above the card so it receives its own taps.
  Widget withFavorite({
    required bool show,
    required bool active,
    required VoidCallback onTap,
  }) {
    if (!show) return this;
    return Stack(
      children: [
        Positioned.fill(child: this),
        Positioned(
          top: 4,
          right: 4,
          child: _FavoriteButton(active: active, onTap: onTap),
        ),
      ],
    );
  }
}

(String, Color, Color)? _statusBadge(ListingStatus status) => switch (status) {
  ListingStatus.sold => ('Vendue', AppColors.track, AppColors.body),
  ListingStatus.draft => ('Brouillon', AppColors.amberSoft, Color(0xFF8A5A00)),
  ListingStatus.reserved => (
    'Réservée',
    AppColors.accentSoft,
    AppColors.accentDark,
  ),
  ListingStatus.active => null,
};

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.badge});

  final (String, Color, Color) badge;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: badge.$2,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      badge.$1,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: badge.$3,
      ),
    ),
  );
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final icon = Icon(
      active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: 18,
      color: active ? AppColors.danger : AppColors.ink,
    );
    return Tooltip(
      message: active ? 'Retirer des favoris' : 'Ajouter aux favoris',
      child: Semantics(
        button: true,
        toggled: active,
        label: 'Favori',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .92),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A0B1A14),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: reduce
                    ? icon
                    : TweenAnimationBuilder<double>(
                        // Re-keyed on every toggle so the heart bounces.
                        key: ValueKey(active),
                        tween: Tween(begin: .7, end: 1),
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.elasticOut,
                        builder: (_, scale, child) =>
                            Transform.scale(scale: scale, child: child),
                        child: icon,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ListingImage extends StatelessWidget {
  const _ListingImage({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return const _ImageFallback();
    final isRemote = Uri.tryParse(path)?.hasScheme == true;
    if (!isRemote) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _ImageFallback(),
      );
    }
    return Image.network(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const _ImageFallback(),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) =>
      const Center(child: Icon(Icons.image_outlined, color: AppColors.muted));
}

/// Box (non-sliver) grid for the overview preview.
class ProfileListingGrid extends StatelessWidget {
  const ProfileListingGrid({
    super.key,
    required this.listings,
    required this.mine,
    this.loading = false,
    this.skeletons = 4,
  });

  final List<Listing> listings;
  final bool mine;
  final bool loading;
  final int skeletons;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final metrics = ProfileGridMetrics(context, constraints.maxWidth);
      final count = loading ? skeletons : listings.length;
      final rows = <Widget>[];
      for (var i = 0; i < count; i += metrics.columns) {
        if (i > 0) rows.add(const SizedBox(height: ProfileGridMetrics.gap));
        rows.add(
          SizedBox(
            height: metrics.extent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < metrics.columns; c++) ...[
                  if (c > 0) const SizedBox(width: ProfileGridMetrics.gap),
                  Expanded(
                    child: i + c >= count
                        ? const SizedBox.shrink()
                        : loading
                        ? ProfileListingSkeleton(list: metrics.list)
                        : ProfileListingCard(
                            listing: listings[i + c],
                            mine: mine,
                            list: metrics.list,
                          ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
      return Column(children: rows);
    },
  );
}

/// Sliver grid for the Annonces tab.
class ProfileListingSliverGrid extends StatelessWidget {
  const ProfileListingSliverGrid({
    super.key,
    required this.listings,
    required this.mine,
    this.loading = false,
  });

  final List<Listing> listings;
  final bool mine;
  final bool loading;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final metrics = ProfileGridMetrics(context, constraints.crossAxisExtent);
      return SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: metrics.columns,
          mainAxisSpacing: ProfileGridMetrics.gap,
          crossAxisSpacing: ProfileGridMetrics.gap,
          mainAxisExtent: metrics.extent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => loading
              ? ProfileListingSkeleton(list: metrics.list)
              : ProfileListingCard(
                  listing: listings[index],
                  mine: mine,
                  list: metrics.list,
                ),
          childCount: loading ? 4 : listings.length,
        ),
      );
    },
  );
}

class ProfileListingSkeleton extends StatelessWidget {
  const ProfileListingSkeleton({super.key, this.list = false});

  final bool list;

  @override
  Widget build(BuildContext context) {
    const text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SkeletonBox(height: 12),
        SizedBox(height: 6),
        SkeletonBox(width: 70, height: 12),
        SizedBox(height: 8),
        SkeletonBox(width: 60, height: 16),
        SizedBox(height: 6),
        SkeletonBox(width: 90, height: 10),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(ProfileGridMetrics.padding),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: ProfileStyle.cardShadow,
      ),
      child: list
          ? const Row(
              children: [
                SkeletonBox(width: 96, height: 96, radius: 13),
                SizedBox(width: 12),
                Expanded(child: text),
              ],
            )
          : const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SkeletonBox(radius: 13, height: double.infinity),
                ),
                SizedBox(height: 8),
                text,
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/profile.dart';
import 'package:nineach/features/profile/widgets/profile_components.dart';
import 'package:nineach/shared/widgets/press_scale.dart';
import 'package:nineach/models/models.dart';

class ProfileInfoRow {
  const ProfileInfoRow(
    this.icon,
    this.text, {
    this.label,
    this.actionIcon,
    this.actionTooltip,
    this.onAction,
  });

  final IconData icon;
  final String text;

  /// Optional small label above [text] (used in the detailed À propos tab).
  final String? label;

  /// Optional trailing button, e.g. "copy the phone number".
  final IconData? actionIcon;
  final String? actionTooltip;
  final VoidCallback? onAction;
}

/// White card with a heading and icon rows.
class ProfileInfoCard extends StatelessWidget {
  const ProfileInfoCard({
    super.key,
    required this.title,
    required this.rows,
    this.footer,
  });

  final String title;
  final List<ProfileInfoRow> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => ProfileCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: ProfileStyle.cardTitle),
        ),
        for (final row in rows) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: row.label == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Icon(row.icon, size: 21, color: AppColors.muted),
              const SizedBox(width: 12),
              Expanded(
                child: row.label == null
                    ? Text(row.text, style: ProfileStyle.body)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.label!, style: ProfileStyle.meta),
                          const SizedBox(height: 2),
                          Text(row.text, style: ProfileStyle.body),
                        ],
                      ),
              ),
              if (row.actionIcon != null && row.onAction != null)
                IconButton(
                  tooltip: row.actionTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(row.actionIcon, color: AppColors.accent),
                  onPressed: row.onAction,
                ),
            ],
          ),
        ],
        if (footer != null) ...[const SizedBox(height: 16), footer!],
      ],
    ),
  );
}

class ProfileStat {
  const ProfileStat(this.value, this.label, {this.semantics});

  final String value;
  final String label;
  final String? semantics;
}

/// One card, three equal cells separated by hairlines.
class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard({super.key, required this.stats});

  final List<ProfileStat> stats;

  @override
  Widget build(BuildContext context) => ProfileCard(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0)
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppColors.line,
                indent: 4,
                endIndent: 4,
              ),
            Expanded(
              child: Semantics(
                label:
                    stats[i].semantics ?? '${stats[i].value} ${stats[i].label}',
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      stats[i].value,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stats[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ProfileStyle.caption,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class ProfileShortcut {
  const ProfileShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int? count;
}

/// Compact 2×2 grid of owner shortcuts.
class ProfileShortcutGrid extends StatelessWidget {
  const ProfileShortcutGrid({super.key, required this.items});

  final List<ProfileShortcut> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < items.length; row += 2) ...[
        if (row > 0) const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _ShortcutTile(item: items[row])),
              const SizedBox(width: 12),
              Expanded(
                child: row + 1 < items.length
                    ? _ShortcutTile(item: items[row + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({required this.item});

  final ProfileShortcut item;

  @override
  Widget build(BuildContext context) {
    final count = item.count ?? 0;
    return PressScale(
      child: Semantics(
        button: true,
        label: count > 0 ? '${item.label}, $count' : item.label,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: ProfileStyle.cardShadow,
          ),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(14),
              splashColor: AppColors.accentSoft,
              highlightColor: AppColors.field,
              child: Container(
                constraints: const BoxConstraints(minHeight: 82),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item.icon,
                            size: 20,
                            color: AppColors.accent,
                          ),
                        ),
                        const Spacer(),
                        if (count > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.field,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentDark,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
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

class AmberStars extends StatelessWidget {
  const AmberStars({super.key, required this.rating, this.size = 14});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final fill = rating - index;
        return Icon(
          fill >= .75
              ? Icons.star_rounded
              : fill >= .25
              ? Icons.star_half_rounded
              : Icons.star_outline_rounded,
          size: size,
          color: fill >= .25 ? AppColors.amber : AppColors.line,
        );
      }),
    ),
  );
}

class ProfileReviewCard extends StatelessWidget {
  const ProfileReviewCard({super.key, required this.review, this.listingTitle});

  final ProfileReview review;
  final String? listingTitle;

  @override
  Widget build(BuildContext context) {
    final initials = review.authorName.isEmpty
        ? '?'
        : review.authorName.characters.first.toUpperCase();
    final date = review.createdAt == null ? null : shortDate(review.createdAt!);
    return Semantics(
      container: true,
      label:
          'Avis de ${review.authorName}, ${review.rating} sur 5'
          '${date == null ? '' : ', $date'}',
      child: ProfileCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.deep,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            AmberStars(
                              rating: review.rating.toDouble(),
                              size: 13,
                            ),
                            if (date != null) ...[
                              const SizedBox(width: 6),
                              Text('· $date', style: ProfileStyle.meta),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(review.comment, style: ProfileStyle.body),
            ],
            if (listingTitle != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.sell_outlined,
                    size: 14,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      listingTitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ProfileStyle.caption,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Large average, stars, count and a 5→1 distribution.
class ProfileRatingSummary extends StatelessWidget {
  const ProfileRatingSummary({
    super.key,
    required this.average,
    required this.count,
    required this.distribution,
  });

  final double average;
  final int count;

  /// Number of reviews per star, index 0 = 1 star … index 4 = 5 stars.
  final List<int> distribution;

  @override
  Widget build(BuildContext context) {
    final total = distribution.fold<int>(0, (a, b) => a + b);
    final value = frenchRating(average);
    return ProfileCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: '$value sur 5, $count avis',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    height: 1.1,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                AmberStars(rating: average, size: 15),
                const SizedBox(height: 4),
                Text('$count avis', style: ProfileStyle.caption),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.5),
                    child: Semantics(
                      label:
                          '$star étoile${star > 1 ? 's' : ''} : '
                          '${distribution[star - 1]} avis',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 12,
                            child: Text(
                              '$star',
                              style: ProfileStyle.meta.copyWith(
                                color: AppColors.body,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.star_rounded,
                            size: 11,
                            color: AppColors.amber,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: total == 0
                                    ? 0
                                    : distribution[star - 1] / total,
                                minHeight: 6,
                                color: AppColors.amber,
                                backgroundColor: AppColors.track,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 18,
                            child: Text(
                              '${distribution[star - 1]}',
                              textAlign: TextAlign.end,
                              style: ProfileStyle.meta,
                            ),
                          ),
                        ],
                      ),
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

/// Small inline empty state that stays inside the content flow.
class ProfileEmptyState extends StatelessWidget {
  const ProfileEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => ProfileCard(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.accent, size: 26),
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: ProfileStyle.body.copyWith(color: AppColors.ink),
        ),
        if (action != null) ...[
          const SizedBox(height: 14),
          ProfileButton(
            label: action!,
            icon: Icons.add_rounded,
            onPressed: onAction ?? () {},
          ),
        ],
      ],
    ),
  );
}

class ReviewCardSkeleton extends StatelessWidget {
  const ReviewCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ProfileCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SkeletonBox(height: 38, circle: true),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 110, height: 12),
                SizedBox(height: 6),
                SkeletonBox(width: 80, height: 10),
              ],
            ),
          ],
        ),
        SizedBox(height: 14),
        SkeletonBox(height: 12),
        SizedBox(height: 6),
        SkeletonBox(width: 180, height: 12),
      ],
    ),
  );
}

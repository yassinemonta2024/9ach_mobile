import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/profile/widgets/profile_cards.dart';
import 'package:nineach/features/profile/widgets/profile_header.dart';
import 'package:nineach/features/profile/widgets/profile_listings.dart';
import 'package:nineach/features/profile/widgets/profile_ui.dart';

/// Placeholder with the same geometry as the loaded profile, so nothing
/// jumps when data arrives.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Semantics(
        label: 'Chargement du profil',
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final avatar = profileAvatarSize(constraints.maxWidth);
                final cover = profileCoverHeight + topInset;
                return ListView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: cover,
                              child: const ColoredBox(color: Color(0xFFDCE8E2)),
                            ),
                            SizedBox(height: avatar * .55 + 8),
                          ],
                        ),
                        Positioned(
                          left: ProfileStyle.pagePadding,
                          top: cover - avatar * .45,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: SkeletonBox(
                              height: avatar - 8,
                              circle: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: ProfileStyle.pagePadding,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 190, height: 24),
                          SizedBox(height: 10),
                          SkeletonBox(width: 230, height: 14),
                          SizedBox(height: 8),
                          SkeletonBox(width: 160, height: 12),
                          SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: SkeletonBox(height: 44, radius: 12),
                              ),
                              SizedBox(width: 8),
                              SkeletonBox(width: 96, height: 44, radius: 12),
                              SizedBox(width: 8),
                              SkeletonBox(width: 44, height: 44, radius: 12),
                            ],
                          ),
                          SizedBox(height: 16),
                        ],
                      ),
                    ),
                    Container(
                      height: 48,
                      color: AppColors.surface,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: const Row(
                        children: [
                          SkeletonBox(width: 52, height: 12),
                          SizedBox(width: 24),
                          SkeletonBox(width: 62, height: 12),
                          SizedBox(width: 24),
                          SkeletonBox(width: 34, height: 12),
                          SizedBox(width: 24),
                          SkeletonBox(width: 58, height: 12),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(ProfileStyle.pagePadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ProfileCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(width: 80, height: 15),
                                SizedBox(height: 16),
                                _RowSkeleton(width: 180),
                                SizedBox(height: 12),
                                _RowSkeleton(width: 150),
                                SizedBox(height: 12),
                                _RowSkeleton(width: 120),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          ProfileCard(
                            child: Row(
                              children: [
                                Expanded(child: _StatSkeleton()),
                                Expanded(child: _StatSkeleton()),
                                Expanded(child: _StatSkeleton()),
                              ],
                            ),
                          ),
                          SizedBox(height: 16),
                          SkeletonBox(width: 150, height: 18),
                          SizedBox(height: 12),
                          ProfileListingGrid(
                            listings: [],
                            mine: false,
                            loading: true,
                            skeletons: 2,
                          ),
                          SizedBox(height: 16),
                          ReviewCardSkeleton(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SkeletonBox(width: 21, height: 21, radius: 6),
      const SizedBox(width: 12),
      SkeletonBox(width: width, height: 13),
    ],
  );
}

class _StatSkeleton extends StatelessWidget {
  const _StatSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SkeletonBox(width: 28, height: 18),
      SizedBox(height: 6),
      SkeletonBox(width: 64, height: 11),
    ],
  );
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/profile/data/profile_data.dart';
import 'package:nineach/features/profile/widgets/profile_ui.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/press_scale.dart';

const profileCoverHeight = 180.0;

double profileAvatarSize(double width) => width < 360 ? 92 : 108;

/// Cover, overlapping avatar, identity and the action row.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.user,
    required this.details,
    required this.mine,
    required this.onBack,
    required this.onTopAction,
    required this.onPrimary,
    required this.onShare,
    required this.onMore,
    required this.onChangePhoto,
  });

  final UserProfile user;
  final ProfileDetails details;
  final bool mine;
  final VoidCallback? onBack;
  final VoidCallback onTopAction;
  final VoidCallback onPrimary;
  final VoidCallback onShare;
  final VoidCallback onMore;
  final VoidCallback onChangePhoto;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final avatar = profileAvatarSize(constraints.maxWidth);
        final coverHeight = profileCoverHeight + topInset;
        final narrow = constraints.maxWidth < 340;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: coverHeight, child: const ProfileCover()),
                    SizedBox(height: avatar * .55 + 8),
                  ],
                ),
                // Top controls.
                Positioned(
                  top: topInset + 8,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      if (onBack != null)
                        _CoverControl(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Retour',
                          onTap: onBack!,
                        ),
                      const Spacer(),
                      _CoverControl(
                        icon: mine
                            ? Icons.settings_outlined
                            : Icons.more_horiz_rounded,
                        tooltip: mine ? 'Paramètres' : 'Plus d’options',
                        onTap: onTopAction,
                      ),
                    ],
                  ),
                ),
                if (mine)
                  Positioned(
                    right: 12,
                    top: coverHeight - 52,
                    child: _CoverControl(
                      icon: Icons.photo_camera_outlined,
                      tooltip: 'Changer la photo de couverture',
                      onTap: onChangePhoto,
                      size: 36,
                    ),
                  ),
                Positioned(
                  left: ProfileStyle.pagePadding,
                  top: coverHeight - avatar * .45,
                  child: _ProfileAvatar(
                    user: user,
                    size: avatar,
                    mine: mine,
                    onChangePhoto: onChangePhoto,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ProfileStyle.pagePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileIdentity(user: user, details: details),
                  const SizedBox(height: 16),
                  _ActionRow(
                    mine: mine,
                    narrow: narrow,
                    onPrimary: onPrimary,
                    onShare: onShare,
                    onMore: onMore,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Fallback cover: deep-emerald gradient with a faint campus motif and a
/// light top scrim so the controls stay legible.
class ProfileCover extends StatelessWidget {
  const ProfileCover({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.deep, AppColors.accent],
      ),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: CustomPaint(painter: _CampusPatternPainter())),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.center,
              colors: [Color(0x33000000), Color(0x00000000)],
            ),
          ),
        ),
      ],
    ),
  );
}

class _CampusPatternPainter extends CustomPainter {
  const _CampusPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: .07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fill = Paint()..color = Colors.white.withValues(alpha: .05);

    // Soft concentric arcs — a quad seen from above.
    final centre = Offset(size.width * .82, size.height * .1);
    for (var r = 40.0; r < size.width; r += 34) {
      canvas.drawCircle(centre, r, stroke);
    }

    // A low skyline of campus buildings along the bottom edge.
    final base = size.height;
    var x = -8.0;
    var i = 0;
    while (x < size.width) {
      final w = 34.0 + (i * 17) % 28;
      final h = 26.0 + (i * 29) % 46;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, base - h, w, h),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, fill);
      if (i % 3 == 1) {
        // A pitched roof every third building.
        final roof = Path()
          ..moveTo(x, base - h)
          ..lineTo(x + w / 2, base - h - math.min(18, w / 2))
          ..lineTo(x + w, base - h)
          ..close();
        canvas.drawPath(roof, fill);
      }
      x += w + 6;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CoverControl extends StatelessWidget {
  const _CoverControl({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => PressScale(
    scale: .92,
    child: Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: SizedBox.square(
          // Hit target stays 44px even when the visual control is smaller.
          dimension: 44,
          child: Center(
            child: Material(
              color: Colors.white.withValues(alpha: .86),
              shape: const CircleBorder(),
              elevation: 0,
              shadowColor: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x1A0B1A14),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: size * .45, color: AppColors.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.user,
    required this.size,
    required this.mine,
    required this.onChangePhoto,
  });

  final UserProfile user;
  final double size;
  final bool mine;
  final VoidCallback onChangePhoto;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Semantics(
          image: true,
          label: 'Photo de profil de ${user.name}',
          excludeSemantics: true,
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: ProfileStyle.avatarShadow,
            ),
            child: Text(
              user.initials,
              style: TextStyle(
                color: AppColors.deep,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                fontSize: size * .32,
              ),
            ),
          ),
        ),
        if (mine)
          Positioned(
            right: -8,
            bottom: -6,
            child: PressScale(
              scale: .9,
              child: Tooltip(
                message: 'Changer la photo de profil',
                child: Semantics(
                  button: true,
                  label: 'Changer la photo de profil',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onChangePhoto,
                    child: SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: const Icon(
                            Icons.photo_camera_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Name, studies, rating line and optional bio.
class ProfileIdentity extends StatelessWidget {
  const ProfileIdentity({super.key, required this.user, required this.details});

  final UserProfile user;
  final ProfileDetails details;

  @override
  Widget build(BuildContext context) {
    final hasRating = user.reviewCount > 0;
    final rating = frenchRating(user.rating);
    final reviews = '${user.reviewCount} avis';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(user.name, style: ProfileStyle.name),
        ),
        const SizedBox(height: 4),
        Text(
          '${user.field} · ${user.school}',
          style: ProfileStyle.body.copyWith(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: hasRating
              ? '$rating sur 5, $reviews, ${user.location}'
              : 'Pas encore d’avis, ${user.location}',
          excludeSemantics: true,
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: [
              if (hasRating) ...[
                const Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: AppColors.amber,
                ),
                Text(
                  rating,
                  style: ProfileStyle.caption.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text('·', style: ProfileStyle.caption),
                Text(reviews, style: ProfileStyle.caption),
              ] else
                const Text('Nouveau membre', style: ProfileStyle.caption),
              const Text('·', style: ProfileStyle.caption),
              const Icon(
                Icons.place_outlined,
                size: 14,
                color: AppColors.muted,
              ),
              Text(user.location, style: ProfileStyle.caption),
            ],
          ),
        ),
        if (details.bio != null) ...[
          const SizedBox(height: 8),
          ExpandableBio(text: details.bio!),
        ],
      ],
    );
  }
}

class ExpandableBio extends StatefulWidget {
  const ExpandableBio({super.key, required this.text});

  final String text;

  @override
  State<ExpandableBio> createState() => _ExpandableBioState();
}

class _ExpandableBioState extends State<ExpandableBio> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: ProfileStyle.body),
        maxLines: 3,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final overflows = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.text,
            style: ProfileStyle.body,
            maxLines: _expanded ? null : 3,
            overflow: _expanded ? null : TextOverflow.ellipsis,
          ),
          if (overflows)
            ProfileTextAction(
              label: _expanded ? 'Afficher moins' : 'Afficher plus',
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
        ],
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.mine,
    required this.narrow,
    required this.onPrimary,
    required this.onShare,
    required this.onMore,
  });

  final bool mine;
  final bool narrow;
  final VoidCallback onPrimary;
  final VoidCallback onShare;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final primaryLabel = mine
        ? (narrow ? 'Modifier' : 'Modifier le profil')
        : 'Contacter';
    return Row(
      children: [
        Expanded(
          child: ProfileButton(
            label: primaryLabel,
            icon: mine
                ? Icons.edit_outlined
                : Icons.chat_bubble_outline_rounded,
            onPressed: onPrimary,
          ),
        ),
        const SizedBox(width: 8),
        if (narrow)
          ProfileSquareButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Partager',
            onPressed: onShare,
          )
        else
          ProfileButton(
            label: 'Partager',
            icon: Icons.ios_share_rounded,
            kind: ProfileButtonKind.outlined,
            onPressed: onShare,
          ),
        const SizedBox(width: 8),
        ProfileSquareButton(
          icon: Icons.more_horiz_rounded,
          tooltip: 'Plus d’options',
          onPressed: onMore,
        ),
      ],
    );
  }
}

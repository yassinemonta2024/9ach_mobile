import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';

class MarketplaceNavigationBar extends StatelessWidget {
  const MarketplaceNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.badges = const {},
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// Unread counts keyed by tab index; shown as a dot on unselected tabs.
  final Map<int, int> badges;

  static const _items = [
    (Icons.grid_view_rounded, 'Explorer'),
    (Icons.star_rounded, 'Favoris'),
    (Icons.add_box_rounded, 'Vendre'),
    (Icons.chat_bubble_rounded, 'Messages'),
    (Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Selected slot is wider so its label fits; widths animate.
                const selectedFlex = 5.0, otherFlex = 3.0;
                final unit =
                    constraints.maxWidth /
                    (selectedFlex + otherFlex * (_items.length - 1));
                return Row(
                  children: List.generate(_items.length, (index) {
                    final item = _items[index];
                    final selected = selectedIndex == index;
                    return AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: unit * (selected ? selectedFlex : otherFlex),
                      child: _MarketplaceNavigationItem(
                        icon: item.$1,
                        label: item.$2,
                        selected: selected,
                        badge: (badges[index] ?? 0) > 0,
                        reduceMotion: reduceMotion,
                        onTap: () => onSelected(index),
                      ),
                    );
                  }),
                );
              },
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
    required this.label,
    required this.selected,
    required this.badge,
    required this.reduceMotion,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool badge;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : const Color(0xFFB9BDC5);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            height: 46,
            padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 0),
            decoration: BoxDecoration(
              color: selected ? AppColors.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  duration: duration,
                  curve: Curves.easeOutBack,
                  scale: selected ? 1.08 : 1,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(icon, size: 24, color: color),
                      if (badge && !selected)
                        Positioned(
                          top: -1,
                          right: -2,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Flexible(
                    child: FadeSlideIn(
                      key: ValueKey(label),
                      offset: const Offset(-6, 0),
                      duration: const Duration(milliseconds: 240),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: TextStyle(
                            color: color,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

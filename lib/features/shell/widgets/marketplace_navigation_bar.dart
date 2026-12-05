import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

/// Floating white navigation bar with a raised emerald "Vendre" button in
/// the centre. Destinations are unchanged; only the presentation is.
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

  static const _sellIndex = 2;
  static const _barHeight = 64.0;
  static const _raise = 18.0;

  static const _items = [
    (Icons.grid_view_rounded, Icons.grid_view_rounded, 'Explorer'),
    (Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Activité'),
    (Icons.add_rounded, Icons.add_rounded, 'Vendre'),
    (Icons.chat_bubble_rounded, Icons.chat_bubble_outline_rounded, 'Messages'),
    (Icons.person_rounded, Icons.person_outline_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottom > 0 ? bottom : 12),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            height: _barHeight + _raise,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  top: _raise,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1F0B1A14),
                          blurRadius: 28,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < _items.length; i++)
                          Expanded(
                            child: i == _sellIndex
                                ? _SellLabel(
                                    selected: selectedIndex == i,
                                    onTap: () => onSelected(i),
                                  )
                                : _NavItem(
                                    icon: selectedIndex == i
                                        ? _items[i].$1
                                        : _items[i].$2,
                                    label: _items[i].$3,
                                    selected: selectedIndex == i,
                                    badge: (badges[i] ?? 0) > 0,
                                    reduceMotion: reduceMotion,
                                    onTap: () => onSelected(i),
                                  ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _SellButton(
                      selected: selectedIndex == _sellIndex,
                      reduceMotion: reduceMotion,
                      onTap: () => onSelected(_sellIndex),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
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
    final color = selected ? AppColors.accent : AppColors.muted;
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        highlightColor: Colors.transparent,
        splashColor: AppColors.accent.withValues(alpha: .08),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: duration,
              curve: Curves.easeOutBack,
              scale: selected ? 1.06 : 1,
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
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label under the raised button; also a tap target.
class _SellLabel extends StatelessWidget {
  const _SellLabel({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Vendre',
            maxLines: 1,
            style: TextStyle(
              color: selected ? AppColors.accent : AppColors.muted,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SellButton extends StatefulWidget {
  const _SellButton({
    required this.selected,
    required this.reduceMotion,
    required this.onTap,
  });

  final bool selected;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  State<_SellButton> createState() => _SellButtonState();
}

class _SellButtonState extends State<_SellButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: widget.selected,
    label: 'Vendre',
    excludeSemantics: true,
    child: GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !widget.reduceMotion ? .94 : 1,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: _down ? AppColors.accentDark : AppColors.accent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: .35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
    ),
  );
}

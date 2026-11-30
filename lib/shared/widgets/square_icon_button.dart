import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 42,
    this.background = AppColors.field,
    this.foreground = AppColors.ink,
    this.border = false,
    this.badge = false,
  });
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;
  final double size;
  final Color background;
  final Color foreground;
  final bool border;
  final bool badge;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: border
            ? const BorderSide(color: AppColors.line)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, color: foreground, size: 21),
              if (badge)
                Positioned(
                  top: size * .24,
                  right: size * .26,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: background, width: 1.5),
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

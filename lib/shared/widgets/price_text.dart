import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

/// "38 TND" with a smaller, muted currency.
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.value, this.size = 15});
  final double value;
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: value.toStringAsFixed(0),
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700),
        ),
        TextSpan(
          text: ' TND',
          style: TextStyle(
            fontSize: size * .62,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 18});
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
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
        color: AppColors.star,
      );
    }),
  );
}

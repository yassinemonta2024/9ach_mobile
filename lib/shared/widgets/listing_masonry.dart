import 'package:flutter/material.dart';

import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/shared/widgets/listing_card.dart';

/// Two staggered columns of product cards.
class ListingMasonry extends StatelessWidget {
  const ListingMasonry({super.key, required this.items});
  final List<Listing> items;

  static const _leftHeights = [196.0, 150.0, 176.0];
  static const _rightHeights = [132.0, 186.0, 160.0];

  @override
  Widget build(BuildContext context) {
    final left = <Widget>[];
    final right = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final row = i ~/ 2;
      final isLeft = i.isEven;
      final heights = isLeft ? _leftHeights : _rightHeights;
      (isLeft ? left : right).add(
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: FadeSlideIn(
            delay: Duration(milliseconds: 60 * (i < 8 ? i : 8)),
            child: ListingCard(
              item: items[i],
              imageHeight: heights[row % heights.length],
            ),
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: left)),
        const SizedBox(width: 14),
        Expanded(child: Column(children: right)),
      ],
    );
  }
}

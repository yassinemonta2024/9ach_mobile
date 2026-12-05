import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/listing/listing_detail_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/price_text.dart';
import 'package:nineach/state/app_controller.dart';

class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.item, this.imageHeight});
  final Listing item;

  /// Fixed image height for masonry layouts; when null the image expands to
  /// fill the space a grid cell gives it.
  final double? imageHeight;

  @override
  Widget build(BuildContext context) {
    final favorite = context.watch<AppController>().favorites.contains(item.id);
    final image = Stack(
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Hero(
              tag: 'reference-${item.id}',
              child: ColoredBox(
                color: AppColors.tileFor(item.id),
                child: _ListingImage(path: item.image),
              ),
            ),
          ),
        ),
        if (!item.isAvailable)
          const Positioned(
            left: 8,
            top: 8,
            child: ListingPill(label: 'Réservé', color: Colors.white),
          )
        else if (item.hasPriceDrop)
          const Positioned(
            left: 8,
            top: 8,
            child: ListingPill(label: 'Prix baissé', color: Colors.white),
          ),
        Positioned(
          right: 0,
          bottom: 0,
          child: _StarBadge(
            active: favorite,
            onTap: () => context.read<AppController>().toggleFavorite(item.id),
          ),
        ),
      ],
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        context.read<AppController>().recordListingView(item.id);
        go(context, ListingDetailScreen(item: item));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: imageHeight == null ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (imageHeight == null)
            Expanded(child: image)
          else
            SizedBox(height: imageHeight, child: image),
          const SizedBox(height: 8),
          PriceText(value: item.price, size: 15),
          const SizedBox(height: 2),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ListingImage extends StatelessWidget {
  const _ListingImage({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final isRemote = Uri.tryParse(path)?.hasScheme == true;
    if (!isRemote) return Image.asset(path, fit: BoxFit.cover);
    return Image.network(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image_outlined, color: AppColors.muted),
      ),
    );
  }
}

class _StarBadge extends StatelessWidget {
  const _StarBadge({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: active ? 'Retirer des favoris' : 'Ajouter aux favoris',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: active ? AppColors.accent : const Color(0xFFC4C8CF),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(10),
            bottomRight: Radius.circular(14),
          ),
        ),
        child: TweenAnimationBuilder<double>(
          // Re-keyed on every toggle so the star pops each time.
          key: ValueKey(active),
          tween: Tween(begin: active ? .4 : .8, end: 1),
          duration: const Duration(milliseconds: 420),
          curve: Curves.elasticOut,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: const Icon(Icons.star_rounded, color: Colors.white, size: 18),
        ),
      ),
    ),
  );
}

class ListingPill extends StatelessWidget {
  const ListingPill({super.key, required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );
}

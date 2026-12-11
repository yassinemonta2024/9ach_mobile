import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/profile.dart' show frenchRating;
import 'package:nineach/features/offers/make_offer_sheet.dart';
import 'package:nineach/features/listings/widgets/seller_card.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/features/reports/report_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/shared/widgets/primary_action_button.dart';
import 'package:nineach/shared/widgets/price_text.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';
import 'package:nineach/shared/widgets/star_rating.dart';
import 'package:nineach/state/app_controller.dart';

class ListingDetailScreen extends StatelessWidget {
  const ListingDetailScreen({super.key, required this.item});
  final Listing item;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final found = app.listingById(item.id) ?? item;
    // Live seller data: rating computed from the reviews, photo, institution.
    final listing = found.copyWith(seller: app.enrichSeller(found.seller));
    final mine = listing.seller.id == app.currentUserId;
    final favorite = app.favorites.contains(listing.id);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final imageHeight = screenHeight * .46;
    final canOffer = listing.isAvailable && !mine;

    return Scaffold(
      backgroundColor: AppColors.tileFor(listing.id),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: imageHeight + 48,
            child: _PhotoGallery(listing: listing),
          ),
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: imageHeight),
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                duration: const Duration(milliseconds: 460),
                offset: const Offset(0, 70),
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: screenHeight - imageHeight,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.line,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          PriceText(value: listing.price, size: 26),
                          if (listing.hasPriceDrop) ...[
                            const SizedBox(width: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                price(listing.previousPrice!),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                conditionLabel(listing.condition),
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        listing.title,
                        style: const TextStyle(
                          fontSize: 24,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        label: listing.seller.reviewCount == 0
                            ? 'Vendeur sans avis pour le moment'
                            : 'Vendeur noté ${frenchRating(listing.seller.rating)} sur 5, '
                                  '${listing.seller.reviewCount} avis',
                        excludeSemantics: true,
                        child: Row(
                          children: [
                            StarRating(rating: listing.seller.rating),
                            const SizedBox(width: 8),
                            Text(
                              listing.seller.reviewCount == 0
                                  ? 'Pas encore d’avis'
                                  : '${frenchRating(listing.seller.rating)} · '
                                        '${listing.seller.reviewCount} avis',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            listing.publishedAt == null
                                ? 'Publiée récemment'
                                : 'Publiée le ${fullDate(listing.publishedAt!)}',
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        listing.description,
                        style: const TextStyle(
                          color: AppColors.body,
                          height: 1.6,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _SpecChip(
                            label: 'Catégorie',
                            value: listing.category,
                          ),
                          if (listing.brand != null)
                            _SpecChip(label: 'Marque', value: listing.brand!),
                          ...listing.specifications.entries.map(
                            (e) => _SpecChip(label: e.key, value: e.value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Divider(),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () => showSellerCard(context, listing),
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          children: [
                            Avatar(user: listing.seller),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    listing.seller.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      listing.seller.school,
                                      listing.location,
                                    ].where((t) => t.isNotEmpty).join(' · '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              listing.publishedAt == null
                                  ? 'Récent'
                                  : shortDate(listing.publishedAt!),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    SquareIconButton(
                      tooltip: 'Retour',
                      icon: Icons.chevron_left_rounded,
                      background: Colors.white,
                      border: true,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    SquareIconButton(
                      tooltip: favorite
                          ? 'Retirer des favoris'
                          : 'Ajouter aux favoris',
                      icon: Icons.star_rounded,
                      background: favorite ? AppColors.accent : Colors.white,
                      foreground: favorite ? Colors.white : AppColors.muted,
                      onPressed: () => app.toggleFavorite(listing.id),
                    ),
                    const SizedBox(width: 10),
                    SquareIconButton(
                      tooltip: 'Signaler',
                      icon: Icons.outlined_flag_rounded,
                      background: Colors.white,
                      foreground: AppColors.muted,
                      onPressed: () => go(
                        context,
                        ReportScreen(
                          target: ReportTarget(
                            type: ReportTargetType.listing,
                            id: listing.id,
                            ownerId: listing.seller.id,
                            label: listing.title,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // An administrator only inspects: no offer, no message.
          if (!app.access.isModerator)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FadeSlideIn(
                delay: const Duration(milliseconds: 220),
                offset: const Offset(0, 40),
                child: _DetailActionBar(
                  listing: listing,
                  mine: mine,
                  canOffer: canOffer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Swipeable photos with a "2 / 4" counter and dots; tap for full screen.
class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery({required this.listing});
  final Listing listing;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.listing.images;
    final many = photos.length > 1;
    return ColoredBox(
      color: AppColors.tileFor(widget.listing.id),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: photos.isEmpty ? 1 : photos.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final image = _ListingImage(
                path: photos.isEmpty ? '' : photos[index],
              );
              return GestureDetector(
                onTap: photos.isEmpty
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          fullscreenDialog: true,
                          builder: (_) =>
                              _FullScreenPhotos(photos: photos, initial: index),
                        ),
                      ),
                // Only the cover flies in from the card.
                child: index == 0
                    ? Hero(tag: 'reference-${widget.listing.id}', child: image)
                    : image,
              );
            },
          ),
          if (many) ...[
            Positioned(
              right: 16,
              bottom: 60,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_page + 1} / ${photos.length}',
                  semanticsLabel: 'Photo ${_page + 1} sur ${photos.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < photos.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _page ? Colors.white : Colors.white60,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FullScreenPhotos extends StatelessWidget {
  const _FullScreenPhotos({required this.photos, required this.initial});
  final List<String> photos;
  final int initial;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    body: PageView.builder(
      controller: PageController(initialPage: initial),
      itemCount: photos.length,
      itemBuilder: (_, index) => InteractiveViewer(
        maxScale: 4,
        child: Center(
          child: _ListingImage(path: photos[index], fit: BoxFit.contain),
        ),
      ),
    ),
  );
}

class _ListingImage extends StatelessWidget {
  const _ListingImage({required this.path, this.fit = BoxFit.cover});

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    const broken = Center(
      child: Icon(Icons.broken_image_outlined, color: AppColors.muted),
    );
    if (path.isEmpty) return broken;
    final isRemote = Uri.tryParse(path)?.hasScheme == true;
    if (!isRemote) return Image.asset(path, fit: fit);
    return Image.network(path, fit: fit, errorBuilder: (_, _, _) => broken);
  }
}

class _SpecChip extends StatelessWidget {
  const _SpecChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label  ',
            style: const TextStyle(color: AppColors.muted),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
      style: const TextStyle(fontSize: 12),
    ),
  );
}

class _DetailActionBar extends StatelessWidget {
  const _DetailActionBar({
    required this.listing,
    required this.mine,
    required this.canOffer,
  });
  final Listing listing;
  final bool mine;
  final bool canOffer;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .06),
          blurRadius: 20,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          children: [
            Expanded(
              child: PrimaryActionButton(
                label: mine
                    ? 'Mon article'
                    : listing.isAvailable
                    ? 'Faire une offre'
                    : 'Réservé',
                detail: listing.isNegotiable ? 'Négociable' : 'Prix fixe',
                onPressed: canOffer
                    ? () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => MakeOfferSheet(listing: listing),
                      )
                    : null,
              ),
            ),
            if (!mine) ...[
              const SizedBox(width: 12),
              SquareIconButton(
                tooltip: 'Écrire au vendeur',
                icon: Icons.chat_bubble_rounded,
                size: 56,
                background: AppColors.accentSoft,
                foreground: AppColors.accentDark,
                onPressed: () => go(context, ChatScreen(listing: listing)),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

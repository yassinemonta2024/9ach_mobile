import 'package:flutter/material.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/listing/listing_detail_screen.dart';
import 'package:nineach/features/listing/widgets/offer_sheet.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/price_text.dart';

/// Pinned card at the top of a chat: what the conversation is about, with a
/// shortcut to make an offer.
class ChatListingBanner extends StatelessWidget {
  const ChatListingBanner({
    super.key,
    required this.listing,
    required this.mine,
  });

  final Listing listing;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final canOffer = listing.isAvailable && !mine;
    final status = switch (listing.status) {
      ListingStatus.active => null,
      ListingStatus.reserved => 'Réservé',
      ListingStatus.sold => 'Vendu',
      ListingStatus.draft => 'Brouillon',
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => go(context, ListingDetailScreen(item: listing)),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ColoredBox(
                      color: AppColors.tileFor(listing.id),
                      child: Image.asset(
                        listing.image,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            PriceText(value: listing.price, size: 14),
                            if (status != null) ...[
                              const SizedBox(width: 8),
                              _Tag(label: status),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (canOffer)
                    TextButton(
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => OfferSheet(listing: listing),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.accentSoft,
                        foregroundColor: AppColors.accentDark,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Offre',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    )
                  else
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        color: AppColors.body,
      ),
    ),
  );
}

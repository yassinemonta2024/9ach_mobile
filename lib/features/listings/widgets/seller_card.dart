import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/data/profile.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/primary_action_button.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';
import 'package:nineach/state/app_controller.dart';

Future<void> showSellerCard(BuildContext context, Listing listing) =>
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fermer',
      barrierColor: Colors.black.withValues(alpha: .45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => SellerCard(listing: listing),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: .94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );

class SellerCard extends StatefulWidget {
  const SellerCard({super.key, required this.listing});
  final Listing listing;

  @override
  State<SellerCard> createState() => _SellerCardState();
}

class _SellerCardState extends State<SellerCard> {
  /// The seller's real public profile (school, field, rating…).
  /// Null without Firebase (widget tests): the listing data is used.
  late final Stream<Map<String, dynamic>?>? _profile =
      currentFirebaseUserOrNull() == null
      ? null
      : watchPublicProfile(widget.listing.seller.id);

  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
    stream: _profile,
    builder: (context, snapshot) => _card(
      context,
      mergePublicProfile(widget.listing.seller, snapshot.data),
      profileDetailsFrom(snapshot.data).bio,
    ),
  );

  Widget _card(BuildContext context, UserProfile seller, String? bio) {
    final listing = widget.listing;
    final app = context.watch<AppController>();
    final ads = app.listings
        .where((l) => l.seller.id == seller.id && l.isAvailable)
        .length;
    final mine = seller.id == app.currentUserId;

    void openChat() {
      Navigator.pop(context);
      go(context, ChatScreen(listing: listing));
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(26),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.muted,
                  ),
                ),
                Center(child: Avatar(user: seller, size: 84)),
                const SizedBox(height: 14),
                Text(
                  seller.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    seller.field,
                    seller.school,
                    seller.location,
                  ].where((text) => text.isNotEmpty).join(' · '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const SizedBox(height: 18),
                if (!mine)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        child: PrimaryActionButton(
                          label: 'Contacter',
                          height: 44,
                          onPressed: openChat,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SquareIconButton(
                        tooltip: 'Message',
                        icon: Icons.chat_bubble_rounded,
                        size: 44,
                        background: AppColors.accentSoft,
                        foreground: AppColors.accentDark,
                        onPressed: openChat,
                      ),
                      const SizedBox(width: 10),
                      SquareIconButton(
                        tooltip: 'Voir le profil',
                        icon: Icons.person_rounded,
                        size: 44,
                        foreground: AppColors.muted,
                        onPressed: () {
                          Navigator.pop(context);
                          go(context, ProfilePage(user: seller));
                        },
                      ),
                    ],
                  ),
                if (bio != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                    child: Text(
                      bio,
                      style: const TextStyle(
                        color: AppColors.body,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                _SellerRow(label: 'Annonces', value: '$ads'),
                _SellerRow(
                  label: 'Avis',
                  value: seller.reviewCount == 0
                      ? 'Pas encore d’avis'
                      : '${frenchRating(seller.rating)} ★ · ${seller.reviewCount} avis',
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SellerRow extends StatelessWidget {
  const _SellerRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Divider(),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        child: Row(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(value, style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    ],
  );
}

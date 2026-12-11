import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/features/favorites/favorites_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/data/profile.dart';
import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/features/offers/received_offers_screen.dart';
import 'package:nineach/features/listings/my_listings_screen.dart';
import 'package:nineach/features/profile/profile_view.dart';
import 'package:nineach/features/settings/settings_screen.dart';
import 'package:nineach/features/profile/widgets/profile_components.dart';
import 'package:nineach/features/reports/report_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/features/listings/create_listing_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/shared/widgets/empty_state.dart';
import 'package:nineach/state/app_controller.dart';

/// The "Profil" tab: my own profile.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = currentFirebaseUserOrNull();
    if (user == null) {
      return const Scaffold(
        body: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Connecte-toi pour voir ton profil',
          message: 'Ton profil, tes annonces et tes avis apparaîtront ici.',
        ),
      );
    }
    // The name from the login is shown at once; ProfilePage then reads the
    // full public profile (school, field…) from Firestore.
    final name = user.displayName ?? 'Membre 9ach';
    return ProfilePage(
      mine: true,
      user: UserProfile(
        id: user.uid,
        name: name,
        initials: initialsFor(name),
        school: '',
        field: '',
        location: '',
      ),
    );
  }
}

/// A member's profile. [mine] switches between the owner view and the
/// public seller view. Profile, listings and reviews come live from
/// Firestore; without Firebase (widget tests) the local data is used.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.user, this.mine = false});
  final UserProfile user;
  final bool mine;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Created once (not in build) so the streams are not restarted.
  late final bool _online = currentFirebaseUserOrNull() != null;
  late final _profile = _online ? watchPublicProfile(widget.user.id) : null;
  late final _listings = _online ? watchSellerListings(widget.user.id) : null;
  late final _reviews = _online ? watchSellerReviews(widget.user.id) : null;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    if (!_online) {
      return _view(
        app,
        user: widget.user,
        details: ProfileDetails.empty,
        listings: app.listings
            .where((listing) => listing.seller.id == widget.user.id)
            .toList(),
        listingsLoading: false,
        reviews: const [],
        reviewsLoading: false,
      );
    }

    return StreamBuilder<Map<String, dynamic>?>(
      stream: _profile,
      builder: (context, profile) => StreamBuilder<List<Listing>>(
        stream: _listings,
        builder: (context, listings) => StreamBuilder<List<ProfileReview>>(
          stream: _reviews,
          builder: (context, reviews) => _view(
            app,
            user: mergePublicProfile(widget.user, profile.data),
            details: profileDetailsFrom(profile.data),
            listings: listings.data ?? const [],
            listingsLoading: !listings.hasData && !listings.hasError,
            reviews: reviews.data ?? const [],
            reviewsLoading: !reviews.hasData && !reviews.hasError,
          ),
        ),
      ),
    );
  }

  Widget _view(
    AppController app, {
    required UserProfile user,
    required ProfileDetails details,
    required List<Listing> listings,
    required bool listingsLoading,
    required List<ProfileReview> reviews,
    required bool reviewsLoading,
  }) {
    // The rating shown is the one computed from the reviews themselves, so the
    // header, the "Avis" tab and the listing pages always agree.
    if (reviews.isNotEmpty) {
      final average =
          reviews.fold<double>(0, (sum, r) => sum + r.rating) / reviews.length;
      user = user.copyWith(rating: average, reviewCount: reviews.length);
    }
    return ProfileView(
      data: ProfileViewData(
        user: user,
        details: details,
        mine: widget.mine,
        listings: listings,
        listingsLoading: listingsLoading,
        reviews: reviews,
        reviewsLoading: reviewsLoading,
        savedSearchCount: app.savedSearches.length,
        favoriteCount: app.favorites.length,
      ),
      actions: ProfileActions(
        onBack: (ModalRoute.of(context)?.canPop ?? false)
            ? () => Navigator.maybePop(context)
            : null,
        onSettings: () => go(context, const SettingsScreen()),
        onEditProfile: () => go(context, const EditProfileScreen()),
        onContact: () => go(context, const MessagesScreen()),
        onShare: () => _share(user),
        onMore: () => _showMore(user),
        onMyListings: () => go(context, const MyListingsScreen()),
        onReceivedOffers: () => go(context, const ReceivedOffersScreen()),
        onSavedSearches: () => go(context, const SearchScreen()),
        onFavorites: () => go(context, const FavoritesScreen()),
        onPublish: () => go(context, const _PublishListingPage()),
      ),
    );
  }

  Future<void> _share(UserProfile user) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${[user.name, user.field, user.school].where((t) => t.isNotEmpty).join(' · ')}, sur 9ach!',
      ),
    );
    if (!mounted) return;
    showActionFeedback(
      context,
      message: 'Profil copié. Tu peux le coller dans une conversation.',
      tone: ActionFeedbackTone.success,
    );
  }

  void _showMore(UserProfile user) {
    showProfileSheet<void>(
      context,
      builder: (sheetContext) {
        void open(Widget page) {
          Navigator.pop(sheetContext);
          go(context, page);
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.mine) ...[
                ProfileSheetAction(
                  icon: Icons.settings_outlined,
                  label: 'Paramètres',
                  onTap: () => open(const SettingsScreen()),
                ),
                ProfileSheetAction(
                  icon: Icons.inventory_2_outlined,
                  label: 'Mes annonces',
                  onTap: () => open(const MyListingsScreen()),
                ),
                ProfileSheetAction(
                  icon: Icons.handshake_outlined,
                  label: 'Offres reçues',
                  onTap: () => open(const ReceivedOffersScreen()),
                ),
              ] else ...[
                ProfileSheetAction(
                  icon: Icons.ios_share_rounded,
                  label: 'Partager le profil',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _share(user);
                  },
                ),
                ProfileSheetAction(
                  icon: Icons.flag_outlined,
                  label: 'Signaler ce profil',
                  destructive: true,
                  onTap: () => open(
                    ReportScreen(
                      target: ReportTarget(
                        type: ReportTargetType.profile,
                        id: user.id,
                        ownerId: user.id,
                        label: user.name,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

/// The sell form opened from the profile, with a way back.
class _PublishListingPage extends StatelessWidget {
  const _PublishListingPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Publier une annonce')),
    body: const CreateListingScreen(),
  );
}

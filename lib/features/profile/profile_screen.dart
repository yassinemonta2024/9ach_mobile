import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/features/favorites/favorites_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/profile/data/profile_data.dart';
import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/features/profile/incoming_offers_screen.dart';
import 'package:nineach/features/profile/my_listings_screen.dart';
import 'package:nineach/features/profile/profile_view.dart';
import 'package:nineach/features/profile/settings_screen.dart';
import 'package:nineach/features/profile/widgets/profile_skeleton.dart';
import 'package:nineach/features/profile/widgets/profile_ui.dart';
import 'package:nineach/features/report/report_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/features/sell/create_listing_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/state/app_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseUser = currentFirebaseUserOrNull();
    if (firebaseUser == null) {
      return const ProfilePage(user: MockMarketplaceRepository.me, mine: true);
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: nineachFirestore
          .collection('publicProfiles')
          .doc(firebaseUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const ProfileSkeleton();
        }
        return ProfilePage(
          user: _profileFromSnapshot(snapshot.data, firebaseUser),
          mine: true,
        );
      },
    );
  }
}

UserProfile _profileFromSnapshot(
  DocumentSnapshot<Map<String, dynamic>>? snapshot,
  User firebaseUser,
) {
  final data = snapshot?.data();
  final name = _text(
    data?['displayName'],
    firebaseUser.displayName ?? 'Membre 9ach',
  );
  return UserProfile(
    id: firebaseUser.uid,
    name: name,
    initials: _initials(name),
    school: _text(data?['school'], 'Université de Tunis'),
    field: _text(data?['field'], 'Membre 9ach'),
    location: _text(data?['location'], 'Campus'),
    rating: (data?['ratingAverage'] as num?)?.toDouble() ?? 0,
    reviewCount: (data?['reviewCount'] as num?)?.toInt() ?? 0,
  );
}

String _text(Object? value, String fallback) {
  final text = value is String ? value.trim() : '';
  return text.isEmpty ? fallback : text;
}

String _initials(String name) => name
    .split(RegExp(r'\s+'))
    .where((word) => word.isNotEmpty)
    .take(2)
    .map((word) => word[0].toUpperCase())
    .join();

/// A member's profile. [mine] switches between the owner view and the
/// public seller view. Data comes from Firestore when a Firebase session is
/// available, otherwise from the local [AppController] (previews and tests).
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.user, this.mine = false});
  final UserProfile user;
  final bool mine;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Stream<Map<String, dynamic>?>? _publicProfile;
  Stream<List<Listing>>? _listings;
  Stream<List<ProfileReview>>? _reviews;
  Completer<void>? _refreshing;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) _connect();
  }

  void _connect() {
    if (currentFirebaseUserOrNull() == null) {
      _publicProfile = _listings = _reviews = null;
      return;
    }
    final source = ProfileDataSource();
    final id = widget.user.id;
    _publicProfile = source.watchPublicProfile(id);
    _listings = source.watchSellerListings(id).map((listings) {
      _finishRefresh();
      return listings;
    });
    _reviews = source.watchSellerReviews(id);
  }

  void _finishRefresh() {
    final pending = _refreshing;
    if (pending != null && !pending.isCompleted) pending.complete();
  }

  Future<void> _refresh() async {
    if (_listings == null) return;
    final pending = _refreshing = Completer<void>();
    setState(_connect);
    await pending.future.timeout(const Duration(seconds: 8), onTimeout: () {});
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    if (_listings == null) {
      // Local fallback: Firebase is not initialised (widget tests, previews).
      return _view(
        app,
        user: widget.user,
        details: ProfileDetails.empty,
        listings: app.listings
            .where((listing) => listing.seller.id == widget.user.id)
            .toList(),
        listingsLoading: false,
        reviews: _localReviews(app),
        reviewsLoading: false,
      );
    }

    return StreamBuilder<Map<String, dynamic>?>(
      stream: _publicProfile,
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

  List<ProfileReview> _localReviews(AppController app) => [
    for (final review in app.reviews)
      if (app.listingById(review.listingId)?.seller.id == widget.user.id)
        ProfileReview(
          id: review.id,
          authorName: 'Vous',
          rating: review.rating,
          comment: review.comment,
          listingId: review.listingId,
          createdAt: review.createdAt,
        ),
  ];

  Widget _view(
    AppController app, {
    required UserProfile user,
    required ProfileDetails details,
    required List<Listing> listings,
    required bool listingsLoading,
    required List<ProfileReview> reviews,
    required bool reviewsLoading,
  }) {
    // Same figures as before the redesign.
    final activeListings = app.listings
        .where((listing) => listing.seller.id == user.id && listing.isAvailable)
        .length;
    final completedPurchases = app.listings
        .where((listing) => listing.status == ListingStatus.sold)
        .length;

    return ProfileView(
      data: ProfileViewData(
        user: user,
        details: details,
        mine: widget.mine,
        listings: listings,
        listingsLoading: listingsLoading,
        reviews: reviews,
        reviewsLoading: reviewsLoading,
        activeListingCount: activeListings,
        transactionCount: completedPurchases,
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
        onChangePhoto: () => showActionFeedback(
          context,
          message:
              'Les photos de profil seront disponibles après l’activation '
              'du stockage sécurisé.',
          tone: ActionFeedbackTone.info,
        ),
        onMyListings: () => go(context, const MyListingsScreen()),
        onIncomingOffers: () => go(context, const IncomingOffersScreen()),
        onSavedSearches: () => go(context, const SearchScreen()),
        onFavorites: () => go(context, const FavoritesScreen()),
        onPublish: () => go(context, const _PublishListingPage()),
        onRefresh: _refresh,
      ),
    );
  }

  Future<void> _share(UserProfile user) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${user.name} — ${user.field} · ${user.school}, sur 9ach!',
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
                  onTap: () => open(const IncomingOffersScreen()),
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
                  onTap: () => open(const ReportScreen()),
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

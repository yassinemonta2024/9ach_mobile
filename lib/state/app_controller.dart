import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/firebase_marketplace_repository.dart';
import '../data/favorites_repository.dart';
import '../data/mock_marketplace_repository.dart';
import '../models/marketplace_models.dart';
import '../services/recommendation_service.dart';

class AppController extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.light;
  bool onboardingDone = false;
  String campus = 'El Manar';
  final Set<String> favorites = {'calc'};
  final List<Listing> listings = [...MockMarketplaceRepository.listings];
  bool catalogLoading = false;
  String? catalogError;
  StreamSubscription<List<Listing>>? _catalogSubscription;
  StreamSubscription<Set<String>>? _favoritesSubscription;
  String? _favoritesUserId;
  final List<String> recentSearches = ['calculatrice', 'chaise bureau'];
  final List<Conversation> conversations = [
    ...MockMarketplaceRepository.conversations(),
  ];
  final List<ChatMessage> _messages = MockMarketplaceRepository.messages(
    DateTime.now(),
  );
  final List<Offer> offers = [];
  final List<MarketplaceReview> reviews = [];
  final List<AppNotification> notifications = [
    AppNotification(
      id: 'welcome',
      title: 'Bienvenue sur 9ach!',
      body: 'Découvre les bonnes affaires disponibles sur ton campus.',
      createdAt: DateTime.now(),
    ),
  ];
  final Set<String> viewedListingIds = {};
  final Set<String> comparisonIds = {};
  final Set<String> savedSearches = {};

  Listing? listingById(String id) {
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  List<Listing> recommendedListings() => MarketplaceDiscovery.recommendations(
    listings,
    currentUserId: MockMarketplaceRepository.me.id,
    favoriteIds: favorites,
    viewedIds: viewedListingIds,
    preferredCategories: const {'Tech', 'Livres'},
  );

  Future<void> loadFirestoreCatalog({
    FirebaseMarketplaceRepository? repository,
  }) async {
    if (catalogLoading) return;
    catalogLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final remoteListings =
          await (repository ?? FirebaseMarketplaceRepository())
              .fetchActiveListings();
      listings
        ..clear()
        ..addAll(remoteListings);
    } catch (_) {
      catalogError = 'Impossible de charger les annonces. Réessaie.';
    } finally {
      catalogLoading = false;
      notifyListeners();
    }
  }

  /// Keeps the public feed aligned with Firestore. In particular, reserved and
  /// sold listings disappear from discovery as soon as their status changes.
  void startFirestoreCatalogStream({
    FirebaseMarketplaceRepository? repository,
  }) {
    if (_catalogSubscription != null) return;
    catalogLoading = true;
    catalogError = null;
    notifyListeners();
    _catalogSubscription = (repository ?? FirebaseMarketplaceRepository())
        .watchActiveListings()
        .listen(
          (remoteListings) {
            listings
              ..clear()
              ..addAll(remoteListings);
            catalogLoading = false;
            catalogError = null;
            notifyListeners();
          },
          onError: (_, _) {
            catalogLoading = false;
            catalogError = 'Impossible de charger les annonces. Réessaie.';
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _catalogSubscription?.cancel();
    _favoritesSubscription?.cancel();
    super.dispose();
  }

  void finishOnboarding() {
    onboardingDone = true;
    notifyListeners();
  }

  void toggleTheme(bool dark) {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setCampus(String value) {
    campus = value;
    notifyListeners();
  }

  void startFirestoreFavoritesStream({FavoritesRepository? repository}) {
    final userId = currentUserId;
    if (_favoritesUserId == userId) return;
    _favoritesSubscription?.cancel();
    _favoritesUserId = userId;
    _favoritesSubscription = (repository ?? FavoritesRepository())
        .watchIds(userId)
        .listen((remoteIds) {
          favorites
            ..clear()
            ..addAll(remoteIds);
          notifyListeners();
        });
  }

  Future<void> toggleFavorite(String id) async {
    final wasSaved = favorites.contains(id);
    if (wasSaved) {
      favorites.remove(id);
    } else {
      favorites.add(id);
    }
    notifyListeners();
    try {
      await FavoritesRepository().setSaved(listingId: id, saved: !wasSaved);
    } catch (_) {
      if (wasSaved) {
        favorites.add(id);
      } else {
        favorites.remove(id);
      }
      notifyListeners();
    }
  }

  void recordListingView(String id) {
    viewedListingIds.add(id);
    notifyListeners();
  }

  void saveSearch(String value) {
    if (value.isNotEmpty) {
      recentSearches.remove(value);
      recentSearches.insert(0, value);
      notifyListeners();
    }
  }

  void toggleSavedSearch(String value) {
    if (value.trim().isEmpty) return;
    if (!savedSearches.add(value.trim())) savedSearches.remove(value.trim());
    notifyListeners();
  }

  bool toggleComparison(String id) {
    if (comparisonIds.contains(id)) {
      comparisonIds.remove(id);
      notifyListeners();
      return true;
    }
    final candidate = listingById(id);
    if (candidate == null || comparisonIds.length >= 3) return false;
    final selected = comparisonIds
        .map(listingById)
        .whereType<Listing>()
        .toList();
    if (selected.isNotEmpty && selected.first.category != candidate.category) {
      return false;
    }
    comparisonIds.add(id);
    notifyListeners();
    return true;
  }

  String get currentUserId {
    try {
      return FirebaseAuth.instance.currentUser?.uid ??
          MockMarketplaceRepository.me.id;
    } catch (_) {
      return MockMarketplaceRepository.me.id;
    }
  }

  /// Messages of one conversation, oldest first.
  List<ChatMessage> messagesIn(String conversationId) =>
      _messages.where((m) => m.conversationId == conversationId).toList()
        ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

  ChatMessage? lastMessageIn(String conversationId) {
    final thread = messagesIn(conversationId);
    return thread.isEmpty ? null : thread.last;
  }

  int unreadIn(String conversationId) => _messages
      .where(
        (m) =>
            m.conversationId == conversationId &&
            m.senderId != currentUserId &&
            !m.read,
      )
      .length;

  /// Conversations sorted by most recent activity.
  List<Conversation> get sortedConversations {
    DateTime latest(Conversation c) =>
        lastMessageIn(c.id)?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
    return [...conversations]..sort((a, b) => latest(b).compareTo(latest(a)));
  }

  /// Returns the conversation about [listing], creating it if needed.
  Conversation conversationFor(Listing listing) {
    for (final c in conversations) {
      if (c.id == listing.id) return c;
    }
    final created = Conversation(
      id: listing.id,
      person: listing.seller,
      listing: listing,
    );
    conversations.add(created);
    return created;
  }

  void markConversationRead(String conversationId) {
    var changed = false;
    for (var i = 0; i < _messages.length; i++) {
      final m = _messages[i];
      if (m.conversationId == conversationId &&
          m.senderId != currentUserId &&
          !m.read) {
        _messages[i] = m.copyWith(read: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  bool sendMessage(String conversationId, String text) {
    final body = text.trim();
    if (body.isEmpty) return false;
    _messages.add(
      ChatMessage(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        conversationId: conversationId,
        senderId: currentUserId,
        text: body,
        sentAt: DateTime.now(),
        read: true,
      ),
    );
    notifyListeners();
    return true;
  }

  void markSold(String id) {
    final i = listings.indexWhere((item) => item.id == id);
    if (i >= 0) {
      listings[i] = listings[i].copyWith(status: ListingStatus.sold);
      notifyListeners();
    }
  }

  bool submitOffer({
    required String listingId,
    required double amount,
    String message = '',
  }) {
    final listing = listingById(listingId);
    if (listing == null ||
        !listing.isAvailable ||
        listing.seller.id == MockMarketplaceRepository.me.id ||
        amount <= 0) {
      return false;
    }
    offers.add(
      Offer(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        listingId: listingId,
        buyerId: MockMarketplaceRepository.me.id,
        amount: amount,
        message: message,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  bool acceptOffer(String offerId) {
    final offerIndex = offers.indexWhere((offer) => offer.id == offerId);
    if (offerIndex < 0) return false;
    final offer = offers[offerIndex];
    final listing = listingById(offer.listingId);
    if (listing == null ||
        !listing.isAvailable ||
        offer.status != OfferStatus.sent) {
      return false;
    }
    offers[offerIndex] = offer.copyWith(status: OfferStatus.accepted);
    for (var index = 0; index < offers.length; index++) {
      final other = offers[index];
      if (index != offerIndex &&
          other.listingId == offer.listingId &&
          other.status == OfferStatus.sent) {
        offers[index] = other.copyWith(status: OfferStatus.rejected);
      }
    }
    final listingIndex = listings.indexWhere((item) => item.id == listing.id);
    listings[listingIndex] = listing.copyWith(status: ListingStatus.reserved);
    notifyListeners();
    return true;
  }

  bool counterOffer(String offerId, double amount) {
    final index = offers.indexWhere((offer) => offer.id == offerId);
    if (index < 0 || amount <= 0 || offers[index].status != OfferStatus.sent) {
      return false;
    }
    offers[index] = offers[index].copyWith(
      status: OfferStatus.countered,
      amount: amount,
    );
    _notify(
      title: 'Contre-offre reçue',
      body: 'Le vendeur propose ${amount.toStringAsFixed(0)} TND.',
      listingId: offers[index].listingId,
    );
    notifyListeners();
    return true;
  }

  bool acceptCounterOffer(String offerId) {
    final index = offers.indexWhere((offer) => offer.id == offerId);
    if (index < 0 || offers[index].status != OfferStatus.countered) {
      return false;
    }
    final listingIndex = listings.indexWhere(
      (listing) => listing.id == offers[index].listingId,
    );
    if (listingIndex < 0 || !listings[listingIndex].isAvailable) {
      return false;
    }
    offers[index] = offers[index].copyWith(status: OfferStatus.accepted);
    listings[listingIndex] = listings[listingIndex].copyWith(
      status: ListingStatus.reserved,
    );
    _notify(
      title: 'Article réservé',
      body: 'Organise maintenant un retrait sur le campus.',
      listingId: offers[index].listingId,
    );
    notifyListeners();
    return true;
  }

  bool confirmPickup(String listingId) {
    final index = listings.indexWhere((listing) => listing.id == listingId);
    if (index < 0 || listings[index].status != ListingStatus.reserved) {
      return false;
    }
    listings[index] = listings[index].copyWith(status: ListingStatus.sold);
    _notify(
      title: 'Transaction confirmée',
      body: 'Le retrait est confirmé. Tu peux laisser un avis.',
      listingId: listingId,
    );
    notifyListeners();
    return true;
  }

  bool leaveReview({
    required String listingId,
    required int rating,
    required String comment,
  }) {
    final listing = listingById(listingId);
    if (listing == null ||
        listing.status != ListingStatus.sold ||
        listing.seller.id == MockMarketplaceRepository.me.id ||
        rating < 1 ||
        rating > 5 ||
        reviews.any((review) => review.listingId == listingId)) {
      return false;
    }
    reviews.add(
      MarketplaceReview(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        listingId: listingId,
        authorId: MockMarketplaceRepository.me.id,
        rating: rating,
        comment: comment.trim(),
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    return true;
  }

  void markNotificationsRead() {
    for (var index = 0; index < notifications.length; index++) {
      notifications[index] = notifications[index].copyWith(read: true);
    }
    notifyListeners();
  }

  void _notify({
    required String title,
    required String body,
    String? listingId,
  }) {
    notifications.insert(
      0,
      AppNotification(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        body: body,
        createdAt: DateTime.now(),
        listingId: listingId,
      ),
    );
  }

  void publishListing({
    required String title,
    required double price,
    required String category,
    required ListingCondition condition,
    required String description,
    String image = 'assets/images/algorithmics_notes.png',
  }) {
    listings.insert(
      0,
      Listing(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        price: price,
        category: category,
        condition: condition,
        location: 'El Manar',
        image: image,
        seller: MockMarketplaceRepository.me,
        description: description,
        publishedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }
}

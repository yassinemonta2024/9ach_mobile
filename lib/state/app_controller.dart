import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nineach/data/chat.dart';
import 'package:nineach/data/favorites.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/data/moderation.dart';
import 'package:nineach/data/offers.dart';
import 'package:nineach/models/models.dart';

/// Data shared by several screens (Chapitre 4 §7 – Provider).
///
/// - settings saved on the phone (campus, searches…);
/// - live Firestore data: listings, favorites, my conversations, my offers.
class AppController extends ChangeNotifier {
  // ---------- Settings (saved on the phone with shared_preferences) ----------
  bool onboardingDone = false;
  String campus = 'El Manar';
  final List<String> recentSearches = [];
  final Set<String> savedSearches = {};
  DateTime notificationsSeenAt = DateTime(0);
  bool _settingsLoaded = false;

  /// Reads the saved settings. Called once by the splash screen.
  Future<void> loadSettings() async {
    if (_settingsLoaded) return;
    _settingsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboardingDone = prefs.getBool('onboardingDone') ?? false;
      campus = prefs.getString('campus') ?? campus;
      recentSearches.addAll(prefs.getStringList('recentSearches') ?? []);
      savedSearches.addAll(prefs.getStringList('savedSearches') ?? []);
      notificationsSeenAt = DateTime.fromMillisecondsSinceEpoch(
        prefs.getInt('notificationsSeenAt') ?? 0,
      );
      notifyListeners();
    } catch (_) {
      // No storage (e.g. widget tests): keep the default values.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboardingDone', onboardingDone);
      await prefs.setString('campus', campus);
      await prefs.setStringList('recentSearches', recentSearches);
      await prefs.setStringList('savedSearches', savedSearches.toList());
      await prefs.setInt(
        'notificationsSeenAt',
        notificationsSeenAt.millisecondsSinceEpoch,
      );
    } catch (_) {
      // Not saved: the value still works until the app is closed.
    }
  }

  void finishOnboarding() {
    onboardingDone = true;
    notifyListeners();
    _save();
  }

  void setCampus(String value) {
    campus = value;
    notifyListeners();
    _save();
  }

  void saveSearch(String value) {
    if (value.isEmpty) return;
    recentSearches
      ..remove(value)
      ..insert(0, value);
    if (recentSearches.length > 10) recentSearches.removeLast();
    notifyListeners();
    _save();
  }

  void toggleSavedSearch(String value) {
    final term = value.trim();
    if (term.isEmpty) return;
    if (!savedSearches.add(term)) savedSearches.remove(term);
    notifyListeners();
    _save();
  }

  // ---------- Listings ----------
  /// Active listings, filled live from Firestore by startFirestoreStreams().
  final List<Listing> listings = [];
  bool catalogLoading = false;
  String? catalogError;

  Listing? listingById(String id) {
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  // ---------- Favorites ----------
  final Set<String> favorites = {};

  Future<void> toggleFavorite(String id) async {
    final wasSaved = favorites.contains(id);
    wasSaved ? favorites.remove(id) : favorites.add(id);
    notifyListeners();
    try {
      await setFavorite(listingId: id, saved: !wasSaved);
    } catch (_) {
      // Undo: the change was not saved.
      wasSaved ? favorites.add(id) : favorites.remove(id);
      notifyListeners();
    }
  }

  // ---------- My account (role, suspension) ----------
  AccountAccess access = const AccountAccess(
    role: AccountRole.member,
    status: AccountStatus.active,
  );
  bool accessLoaded = false;

  // ---------- Conversations and offers ----------
  List<ChatThread> threads = [];
  bool threadsLoaded = false;
  List<Offer> sentOffers = [];
  List<Offer> receivedOffers = [];

  /// The logged-in user's id, or '' when nobody is logged in.
  String get currentUserId {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {
      return ''; // Firebase not started (widget tests).
    }
  }

  /// Number of conversations with a message I have not read (tab badge).
  int get unreadMessages =>
      threads.where((t) => t.isUnreadFor(currentUserId)).length;

  /// Built from the live data: new offers, answers to my offers, new messages.
  List<AppNotification> get notifications {
    final list = <AppNotification>[
      for (final offer in receivedOffers)
        if (offer.status == 'pending')
          AppNotification(
            id: 'offer-${offer.id}',
            kind: NotificationKind.offerReceived,
            title: 'Nouvelle offre',
            body:
                '${offer.buyerName} propose ${offer.amount.toStringAsFixed(0)} DT pour « ${offer.listingTitle} ».',
            createdAt: offer.createdAt,
            listingId: offer.listingId,
          ),
      for (final offer in sentOffers)
        if (offer.status != 'pending')
          AppNotification(
            id: 'answer-${offer.id}',
            kind: NotificationKind.offerAnswered,
            title: offer.status == 'accepted'
                ? 'Offre acceptée 🎉'
                : 'Offre refusée',
            body:
                'Ton offre de ${offer.amount.toStringAsFixed(0)} DT pour « ${offer.listingTitle} ».',
            createdAt: offer.updatedAt,
            listingId: offer.listingId,
          ),
      for (final thread in threads)
        if (thread.isUnreadFor(currentUserId))
          AppNotification(
            id: 'message-${thread.id}',
            kind: NotificationKind.message,
            title: 'Message de ${thread.otherUser.name}',
            body: thread.lastMessage,
            createdAt: thread.lastMessageAt,
            listingId: thread.listing.id,
            thread: thread,
          ),
    ];
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int get unreadNotifications => notifications
      .where((n) => n.createdAt.isAfter(notificationsSeenAt))
      .length;

  void markNotificationsRead() {
    notificationsSeenAt = DateTime.now();
    notifyListeners();
    _save();
  }

  // ---------- Live Firestore streams ----------
  final List<StreamSubscription<Object?>> _subscriptions = [];
  String? _streamsUserId;

  /// Starts listening to everything of the logged-in user. Called by the
  /// shell after login; does nothing if already started for this user.
  void startFirestoreStreams() {
    final userId = currentUserId;
    if (_streamsUserId == userId) return;
    stopFirestoreStreams();
    _streamsUserId = userId;
    catalogLoading = true;
    catalogError = null;

    _subscriptions.addAll([
      // Reserved and sold listings leave the feed as soon as they change.
      watchActiveListings().listen(
        (remote) {
          listings
            ..clear()
            ..addAll(remote);
          catalogLoading = false;
          catalogError = null;
          notifyListeners();
        },
        onError: (_) {
          catalogLoading = false;
          catalogError = 'Impossible de charger les annonces. Réessaie.';
          notifyListeners();
        },
      ),
      watchFavoriteIds(userId).listen((ids) {
        favorites
          ..clear()
          ..addAll(ids);
        notifyListeners();
      }, onError: (_) {}),
      watchMyAccess(userId).listen((value) {
        access = value;
        accessLoaded = true;
        notifyListeners();
      }, onError: (_) {}),
      watchThreads().listen((list) {
        threads = list;
        threadsLoaded = true;
        notifyListeners();
      }, onError: (_) {}),
      watchSentOffers(userId).listen((list) {
        sentOffers = list;
        notifyListeners();
      }, onError: (_) {}),
      watchReceivedOffers(userId).listen((list) {
        receivedOffers = list;
        notifyListeners();
      }, onError: (_) {}),
    ]);
    notifyListeners();
  }

  /// Called on logout, so the next user does not see these data.
  void stopFirestoreStreams() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _streamsUserId = null;
    threads = [];
    threadsLoaded = false;
    accessLoaded = false;
    access = const AccountAccess(
      role: AccountRole.member,
      status: AccountStatus.active,
    );
    sentOffers = [];
    receivedOffers = [];
  }

  @override
  void dispose() {
    stopFirestoreStreams();
    super.dispose();
  }
}

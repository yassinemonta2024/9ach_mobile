import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/data/listings.dart';
import 'package:nineach/data/favorites.dart';
import 'package:nineach/data/local/mock_data.dart';
import 'package:nineach/models/models.dart';

class AppController extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.light;
  bool onboardingDone = false;
  String campus = 'El Manar';
  final Set<String> favorites = {'calc'};
  final List<Listing> listings = [...MockData.listings];
  bool catalogLoading = false;
  String? catalogError;
  StreamSubscription<List<Listing>>? _catalogSubscription;
  StreamSubscription<Set<String>>? _favoritesSubscription;
  String? _favoritesUserId;
  final List<String> recentSearches = ['calculatrice', 'chaise bureau'];
  final List<Conversation> conversations = [
    ...MockData.conversations(),
  ];
  final List<ChatMessage> _messages = MockData.messages(
    DateTime.now(),
  );
  final List<AppNotification> notifications = [
    AppNotification(
      id: 'welcome',
      title: 'Bienvenue sur 9ach!',
      body: 'Découvre les bonnes affaires disponibles sur ton campus.',
      createdAt: DateTime.now(),
    ),
  ];
  final Set<String> savedSearches = {};

  Listing? listingById(String id) {
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }

  Future<void> loadFirestoreCatalog() async {
    if (catalogLoading) return;
    catalogLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final remoteListings = await fetchActiveListings();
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
  void startFirestoreCatalogStream() {
    if (_catalogSubscription != null) return;
    catalogLoading = true;
    catalogError = null;
    notifyListeners();
    _catalogSubscription = watchActiveListings().listen(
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

  void startFirestoreFavoritesStream() {
    final userId = currentUserId;
    if (_favoritesUserId == userId) return;
    _favoritesSubscription?.cancel();
    _favoritesUserId = userId;
    _favoritesSubscription = watchFavoriteIds(userId).listen((remoteIds) {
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
      await setFavorite(listingId: id, saved: !wasSaved);
    } catch (_) {
      if (wasSaved) {
        favorites.add(id);
      } else {
        favorites.remove(id);
      }
      notifyListeners();
    }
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

  String get currentUserId {
    try {
      return FirebaseAuth.instance.currentUser?.uid ??
          MockData.me.id;
    } catch (_) {
      return MockData.me.id;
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

  void markNotificationsRead() {
    for (var index = 0; index < notifications.length; index++) {
      notifications[index] = notifications[index].copyWith(read: true);
    }
    notifyListeners();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nineach/models/listing.dart';
import 'package:nineach/models/user_profile.dart';

/// One conversation (`conversations/{id}`) as seen by the logged-in user.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.listing,
    required this.otherUser,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastMessageSenderId,
    this.lastReadAt = const {},
  });

  final String id;

  /// The listing snapshot saved when the conversation was created.
  final Listing listing;

  /// The other person: the seller if I am the buyer, the buyer otherwise.
  final UserProfile otherUser;
  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastMessageSenderId;

  /// When each participant last opened the chat (user id -> time).
  final Map<String, DateTime> lastReadAt;

  DateTime readTimeOf(String userId) => lastReadAt[userId] ?? DateTime(0);

  /// True if the other person wrote after I last opened the chat.
  bool isUnreadFor(String userId) =>
      lastMessage.isNotEmpty &&
      lastMessageSenderId != userId &&
      lastMessageAt.isAfter(readTimeOf(userId));

  /// Chapitre 5 §4: JSON map -> Dart object. Firestore gives the map
  /// (`doc.data()`); the document id is added under `id`.
  factory ChatThread.fromJson(Map<String, dynamic> data, String currentUserId) {
    final seller = _member(data['sellerId'], data['sellerName']);
    final buyer = _member(data['buyerId'], data['buyerName']);
    return ChatThread(
      id: data['id'] as String? ?? '',
      listing: Listing(
        id: data['listingId'] as String? ?? '',
        title: data['listingTitle'] as String? ?? 'Annonce',
        price: (data['listingPrice'] as num?)?.toDouble() ?? 0,
        image: data['listingImageUrl'] as String? ?? '',
        seller: seller,
        category: 'Autres',
        condition: ListingCondition.good,
        location: 'Campus',
      ),
      otherUser: seller.id == currentUserId ? buyer : seller,
      lastMessage: data['lastMessageText'] as String? ?? '',
      lastMessageAt: _date(data['lastMessageAt']),
      lastMessageSenderId: data['lastMessageSenderId'] as String? ?? '',
      lastReadAt: {
        for (final entry
            in (data['lastReadAt'] as Map<String, dynamic>? ?? {}).entries)
          // null = my "read" write is still on its way to the server.
          entry.key: entry.value == null ? DateTime.now() : _date(entry.value),
      },
    );
  }
}

/// One message (`conversations/{id}/messages/{messageId}`).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;

  /// Chapitre 5 §4: JSON map -> Dart object. Firestore gives the map
  /// (`doc.data()`); the document id is added under `id`.
  factory ChatMessage.fromJson(Map<String, dynamic> data) {
    return ChatMessage(
      id: data['id'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      // A message I just sent has no server time yet (null): use the phone's
      // time saved with it, otherwise it shows as "1970" for a moment.
      sentAt: _date(data['createdAt'] ?? data['clientCreatedAt']),
    );
  }
}

UserProfile _member(Object? id, Object? name) {
  final displayName = name as String? ?? 'Membre 9ach';
  return UserProfile(
    id: id as String? ?? '',
    name: displayName,
    initials: initialsFor(displayName),
    school: '',
    field: '',
    location: '',
  );
}

DateTime _date(Object? value) =>
    value is Timestamp ? value.toDate() : DateTime(0);

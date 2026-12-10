import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nineach/models/user_profile.dart';

class ChatThread {
  const ChatThread({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingPrice,
    required this.listingImageUrl,
    required this.otherUser,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastMessageSenderId,
  });

  final String id;
  final String listingId;
  final String listingTitle;
  final double listingPrice;
  final String listingImageUrl;
  final UserProfile otherUser;
  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastMessageSenderId;

  factory ChatThread.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
    String currentUserId,
  ) {
    final data = document.data()!;
    final sellerId = data['sellerId'] as String? ?? '';
    final otherIsSeller = sellerId != currentUserId;
    final name =
        (otherIsSeller ? data['sellerName'] : data['buyerName']) as String? ??
        'Membre 9ach';
    final otherId = otherIsSeller
        ? sellerId
        : data['buyerId'] as String? ?? 'membre-inconnu';
    return ChatThread(
      id: document.id,
      listingId: data['listingId'] as String? ?? '',
      listingTitle: data['listingTitle'] as String? ?? 'Annonce',
      listingPrice: (data['listingPrice'] as num?)?.toDouble() ?? 0,
      listingImageUrl: data['listingImageUrl'] as String? ?? '',
      otherUser: UserProfile(
        id: otherId,
        name: name,
        initials: initialsFor(name),
        school: 'Université de Tunis',
        field: 'Membre 9ach',
        location: 'Campus',
      ),
      lastMessage: data['lastMessageText'] as String? ?? '',
      lastMessageAt:
          (data['lastMessageAt'] as Timestamp?)?.toDate() ?? DateTime(0),
      lastMessageSenderId: data['lastMessageSenderId'] as String? ?? '',
    );
  }
}

class FirestoreChatMessage {
  const FirestoreChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  factory FirestoreChatMessage.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    return FirestoreChatMessage(
      id: document.id,
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0),
    );
  }
}

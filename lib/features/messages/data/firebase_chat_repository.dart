import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/models/marketplace_models.dart';

const int chatMessageMaxLength = 2000;

String? normalizeChatText(String value) {
  final text = value.trim();
  if (text.isEmpty || text.length > chatMessageMaxLength) return null;
  return text;
}

String conversationIdFor({
  required String listingId,
  required String firstUserId,
  required String secondUserId,
}) {
  final participants = [firstUserId, secondUserId]..sort();
  return 'listing_$listingId--${participants.join('--')}';
}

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
        initials: _initials(name),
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

class FirebaseChatRepository {
  FirebaseChatRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<List<ChatThread>> watchThreads() {
    final user = _requireUser();
    return _firestore
        .collection('conversations')
        .where('participantIds', arrayContains: user.uid)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map(
                    (document) => ChatThread.fromFirestore(document, user.uid),
                  )
                  .toList()
                ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt)),
        );
  }

  Stream<List<FirestoreChatMessage>> watchMessages(String conversationId) =>
      _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('createdAt', descending: false)
          .limit(30)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map(FirestoreChatMessage.fromFirestore)
                .toList(growable: false),
          );

  Future<void> sendText({
    required Listing listing,
    required String text,
  }) async {
    final message = normalizeChatText(text);
    if (message == null) {
      throw const AuthException(
        'Écris un message de 1 à 2 000 caractères avant de l’envoyer.',
      );
    }
    final user = _requireUser();
    final conversationId = conversationIdFor(
      listingId: listing.id,
      firstUserId: user.uid,
      secondUserId: listing.seller.id,
    );
    final conversation = _firestore
        .collection('conversations')
        .doc(conversationId);
    final messageDocument = conversation.collection('messages').doc();
    final buyerName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : 'Membre 9ach';

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(conversation);
      final existingData = existing.data();
      final sellerId = existingData?['sellerId'] as String?;
      final buyerId = existingData?['buyerId'] as String?;
      final recipientId = existing.exists
          ? (sellerId == user.uid ? buyerId ?? '' : sellerId ?? '')
          : listing.seller.id;
      if (recipientId.isEmpty || recipientId == user.uid) {
        throw const AuthException(
          'Impossible d’identifier le destinataire du message.',
        );
      }
      final summary = <String, Object>{
        'lastMessageText': message,
        'lastMessageType': 'text',
        'lastMessageSenderId': user.uid,
        'lastMessageAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (existing.exists) {
        transaction.update(conversation, summary);
      } else {
        if (listing.seller.id == user.uid) {
          throw const AuthException(
            'Tu ne peux pas ouvrir une conversation avec toi-même.',
          );
        }
        transaction.set(conversation, {
          'listingId': listing.id,
          'listingTitle': listing.title,
          'listingPrice': listing.price,
          'listingImageUrl': listing.image,
          'sellerId': listing.seller.id,
          'sellerName': listing.seller.name,
          'buyerId': user.uid,
          'buyerName': buyerName,
          'participantIds': [user.uid, listing.seller.id]..sort(),
          ...summary,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(messageDocument, {
        'senderId': user.uid,
        'recipientId': recipientId,
        'type': 'text',
        'text': message,
        'createdAt': FieldValue.serverTimestamp(),
        'clientCreatedAt': Timestamp.now(),
      });
    });
  }

  String conversationIdForListing(Listing listing) {
    final user = _requireUser();
    return conversationIdFor(
      listingId: listing.id,
      firstUserId: user.uid,
      secondUserId: listing.seller.id,
    );
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour envoyer un message.');
    }
    return user;
  }
}

String _initials(String name) {
  final initials = name
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word[0].toUpperCase())
      .join();
  return initials.isEmpty ? '9A' : initials;
}

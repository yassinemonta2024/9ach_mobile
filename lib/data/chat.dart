// Chat functions: list the conversations, read and send messages.
//
// Firestore structure:
//   conversations/{conversationId}             (one per listing + buyer)
//   conversations/{conversationId}/messages/   (the messages)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/models/models.dart';

const int chatMessageMaxLength = 2000;

/// The trimmed text, or null if it is empty or too long.
String? normalizeChatText(String value) {
  final text = value.trim();
  if (text.isEmpty || text.length > chatMessageMaxLength) return null;
  return text;
}

/// Same id for both people: the two user ids are sorted.
String conversationIdFor({
  required String listingId,
  required String firstUserId,
  required String secondUserId,
}) {
  final participants = [firstUserId, secondUserId]..sort();
  return 'listing_$listingId--${participants.join('--')}';
}

/// Listens to the conversations of the logged-in user, newest first.
Stream<List<ChatThread>> watchThreads() {
  final user = _requireUser();
  return nineachFirestore
      .collection('conversations')
      .where('participantIds', arrayContains: user.uid)
      .snapshots()
      .map((snapshot) {
        final threads = snapshot.docs
            .map((doc) => ChatThread.fromFirestore(doc, user.uid))
            .toList();
        threads.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
        return threads;
      });
}

/// Listens to the last 30 messages of one conversation.
Stream<List<FirestoreChatMessage>> watchMessages(String conversationId) {
  return nineachFirestore
      .collection('conversations')
      .doc(conversationId)
      .collection('messages')
      .orderBy('createdAt', descending: false)
      .limit(30)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(FirestoreChatMessage.fromFirestore).toList(),
      );
}

/// The conversation id between the logged-in user and the seller.
String conversationIdForListing(Listing listing) {
  final user = _requireUser();
  return conversationIdFor(
    listingId: listing.id,
    firstUserId: user.uid,
    secondUserId: listing.seller.id,
  );
}

/// Sends a text message about [listing]. Creates the conversation the
/// first time, then adds the message and updates the "last message" preview.
Future<void> sendChatMessage({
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
  final db = nineachFirestore;
  final conversation = db
      .collection('conversations')
      .doc(conversationIdForListing(listing));
  final messageDocument = conversation.collection('messages').doc();

  // A transaction: read the conversation, then write everything together.
  await db.runTransaction((transaction) async {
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
        'buyerName': displayNameOf(user),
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

User _requireUser() {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour envoyer un message.');
  }
  return user;
}

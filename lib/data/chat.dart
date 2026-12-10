// Chat functions: list the conversations, read and send messages.
//
// Firestore structure:
//   conversations/{conversationId}             (one per listing + buyer)
//   conversations/{conversationId}/messages/   (the messages)
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/firebase/firestore_database.dart';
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

CollectionReference<Map<String, dynamic>> get _conversations =>
    nineachFirestore.collection('conversations');

/// Listens to the conversations of the logged-in user, newest first.
Stream<List<ChatThread>> watchThreads() {
  final user = _requireUser();
  return _conversations
      .where('participantIds', arrayContains: user.uid)
      .snapshots()
      .map((snapshot) {
        final threads = snapshot.docs
            .map(
              (doc) =>
                  ChatThread.fromJson({...doc.data(), 'id': doc.id}, user.uid),
            )
            .toList();
        threads.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
        return threads;
      });
}

/// Listens to one conversation (null while it does not exist yet).
/// Used by the chat screen for the "seen" ticks.
Stream<ChatThread?> watchConversation(String conversationId) {
  final user = _requireUser();
  return _conversations
      .doc(conversationId)
      .snapshots()
      .map(
        (doc) => doc.exists
            ? ChatThread.fromJson({...doc.data()!, 'id': doc.id}, user.uid)
            : null,
      );
}

/// True if the conversation already exists (at least one message was sent).
///
/// The conversation id always contains my user id, so if it existed I would
/// be a participant and allowed to read it. "permission-denied" can therefore
/// only mean "it does not exist yet" (older security rules refuse to read a
/// missing document instead of returning "not found").
Future<bool> conversationExists(String conversationId) async {
  try {
    final document = await _conversations.doc(conversationId).get();
    return document.exists;
  } on FirebaseException catch (error) {
    if (error.code == 'permission-denied') return false;
    rethrow;
  }
}

/// Listens to the last [limit] messages of one conversation, NEWEST FIRST
/// (the chat list is drawn from the bottom up).
Stream<List<ChatMessage>> watchMessages(
  String conversationId, {
  int limit = 50,
}) {
  return _conversations
      .doc(conversationId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => ChatMessage.fromJson({...doc.data(), 'id': doc.id}))
            .toList(),
      );
}

/// Saves "I have read this conversation now" (for unread counts and ticks).
Future<void> markConversationRead(String conversationId) async {
  final user = _requireUser();
  await _conversations.doc(conversationId).update({
    'lastReadAt.${user.uid}': FieldValue.serverTimestamp(),
  });
}

/// Sends [text] to [otherUser] about [listing].
///
/// The first message also creates the conversation: the buyer starts it from
/// a listing, or the seller from an offer they received.
/// Both writes are sent together in one batch: all or nothing.
Future<void> sendChatMessage({
  required Listing listing,
  required UserProfile otherUser,
  required String text,
}) async {
  final message = normalizeChatText(text);
  if (message == null) {
    throw const AuthException(
      'Écris un message de 1 à 2 000 caractères avant de l’envoyer.',
    );
  }
  final user = _requireUser();
  if (otherUser.id.isEmpty || otherUser.id == user.uid) {
    throw const AuthException(
      'Tu ne peux pas ouvrir une conversation avec toi-même.',
    );
  }
  try {
    await _writeMessage(listing, user, otherUser, message);
  } on FirebaseException catch (error) {
    debugPrint('sendChatMessage failed: ${error.code} ${error.message}');
    throw AuthException(switch (error.code) {
      'permission-denied' =>
        'Message refusé par les règles de sécurité Firestore '
            '(permission-denied).',
      'unavailable' => 'Pas de connexion. Réessaie dans un instant.',
      _ => 'Message non envoyé (${error.code}). Réessaie.',
    });
  }
}

Future<void> _writeMessage(
  Listing listing,
  User user,
  UserProfile otherUser,
  String message,
) async {
  final conversation = _conversations.doc(
    conversationIdFor(
      listingId: listing.id,
      firstUserId: user.uid,
      secondUserId: otherUser.id,
    ),
  );
  final exists = await conversationExists(conversation.id);

  final lastMessage = {
    'lastMessageText': message,
    'lastMessageType': 'text',
    'lastMessageSenderId': user.uid,
    'lastMessageAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  final batch = nineachFirestore.batch();
  if (exists) {
    batch.update(conversation, lastMessage);
  } else {
    final iAmSeller = listing.seller.id == user.uid;
    batch.set(conversation, {
      'listingId': listing.id,
      'listingTitle': listing.title,
      'listingPrice': listing.price,
      'listingImageUrl': listing.image,
      'sellerId': listing.seller.id,
      'sellerName': listing.seller.name,
      'buyerId': iAmSeller ? otherUser.id : user.uid,
      'buyerName': iAmSeller ? otherUser.name : displayNameOf(user),
      'participantIds': [user.uid, otherUser.id]..sort(),
      ...lastMessage,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
  batch.set(conversation.collection('messages').doc(), {
    'senderId': user.uid,
    'recipientId': otherUser.id,
    'type': 'text',
    'text': message,
    'createdAt': FieldValue.serverTimestamp(),
    'clientCreatedAt': Timestamp.now(),
  });
  await batch.commit();
}

User _requireUser() {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour envoyer un message.');
  }
  return user;
}

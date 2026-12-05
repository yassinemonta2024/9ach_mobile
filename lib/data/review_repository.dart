import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';

/// Writes one immutable review for an accepted, completed transaction.
class ReviewRepository {
  ReviewRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static String idFor(String listingId, String buyerId) =>
      '$listingId--$buyerId';

  Future<void> submit({
    required String listingId,
    required String sellerId,
    required String offerId,
    required int rating,
    required String comment,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour laisser un avis.');
    }
    if (rating < 1 || rating > 5) {
      throw const AuthException('Choisis une note entre 1 et 5.');
    }
    if (comment.trim().isEmpty || comment.trim().length > 500) {
      throw const AuthException(
        'Le commentaire doit contenir entre 1 et 500 caractères.',
      );
    }

    await _firestore.collection('reviews').doc(idFor(listingId, user.uid)).set({
      'listingId': listingId,
      'sellerId': sellerId,
      'buyerId': user.uid,
      'offerId': offerId,
      'authorName': user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Membre 9ach',
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/firebase/firebase_services.dart';

/// Stores saved listings below the signed-in user's profile. Keeping this
/// relation private avoids putting a list of user IDs on public listings.
class FavoritesRepository {
  FavoritesRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? nineachFirestore;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<Set<String>> watchIds(String userId) => _firestore
      .collection('users')
      .doc(userId)
      .collection('favorites')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((document) => document.id).toSet());

  Future<void> setSaved({
    required String listingId,
    required bool saved,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Connecte-toi pour enregistrer une annonce.');
    }
    final favorite = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('favorites')
        .doc(listingId);
    if (!saved) {
      await favorite.delete();
      return;
    }
    await favorite.set({
      'listingId': listingId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

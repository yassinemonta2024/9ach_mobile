// Favorites functions: save, remove and read the user's liked listings.
//
// Same style as auth.dart: simple functions that call Firebase
// directly. Each like is one document in Firestore:
//   users/{uid}/favorites/{listingId}
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';

/// Adds the listing to the favorites ([saved] = true) or removes it (false).
Future<void> setFavorite({
  required String listingId,
  required bool saved,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw const AuthException('Connecte-toi pour enregistrer une annonce.');
  }

  final favorite = nineachFirestore
      .collection('users')
      .doc(user.uid)
      .collection('favorites')
      .doc(listingId);

  if (saved) {
    await favorite.set({
      'listingId': listingId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } else {
    await favorite.delete();
  }
}

/// Listens to the user's favorites. Gives the new list of listing ids
/// every time a like is added or removed.
Stream<Set<String>> watchFavoriteIds(String userId) {
  return nineachFirestore
      .collection('users')
      .doc(userId)
      .collection('favorites')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
}

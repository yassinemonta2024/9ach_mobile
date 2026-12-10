// Review function: leave a review (avis) on a seller after a purchase.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/data/auth.dart';

/// The review id: one buyer can leave only one review per listing.
String reviewIdFor(String listingId, String buyerId) => '$listingId--$buyerId';

/// Saves the review in `reviews/{listingId--buyerId}`.
Future<void> submitReview({
  required String listingId,
  required String sellerId,
  required String offerId,
  required int rating,
  required String comment,
}) async {
  final user = FirebaseAuth.instance.currentUser;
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

  await nineachFirestore
      .collection('reviews')
      .doc(reviewIdFor(listingId, user.uid))
      .set({
        'listingId': listingId,
        'sellerId': sellerId,
        'buyerId': user.uid,
        'offerId': offerId,
        'authorName': displayNameOf(user),
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
}

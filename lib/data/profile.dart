import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firestore_database.dart';
import 'package:nineach/models/models.dart';

// Profile functions: read a user's public profile, listings and reviews.
// They only read data, nothing here writes to Firestore.

User? currentFirebaseUserOrNull() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

/// Listens to a user's public profile (`publicProfiles/{uid}`).
Stream<Map<String, dynamic>?> watchPublicProfile(String uid) {
  return nineachFirestore
      .collection('publicProfiles')
      .doc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data());
}

/// Every public profile, keyed by uid (small community: one read for the
/// whole feed instead of one per listing).
Stream<Map<String, Map<String, dynamic>>> watchAllPublicProfiles() {
  return nineachFirestore
      .collection('publicProfiles')
      .limit(500)
      .snapshots()
      .map((snapshot) => {for (final doc in snapshot.docs) doc.id: doc.data()});
}

/// The most recent reviews of the whole community, newest first. Used to
/// compute every seller's average and to notify a seller of a new review.
Stream<List<ProfileReview>> watchRecentReviews() {
  return nineachFirestore.collection('reviews').limit(1000).snapshots().map((
    snapshot,
  ) {
    final reviews = snapshot.docs
        .map((doc) => reviewFromFirestore(doc.id, doc.data()))
        .toList();
    reviews.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return reviews;
  });
}

/// Average and count per seller, from the reviews themselves (the stored
/// `ratingAverage` of the demo profiles is a fixed placeholder).
Map<String, SellerRating> sellerRatingsFrom(Iterable<ProfileReview> reviews) {
  final sums = <String, (int, int)>{};
  for (final review in reviews) {
    final seller = review.sellerId;
    if (seller == null || review.rating < 1) continue;
    final (total, count) = sums[seller] ?? (0, 0);
    sums[seller] = (total + review.rating, count + 1);
  }
  return {
    for (final MapEntry(key: seller, value: (total, count)) in sums.entries)
      seller: SellerRating(average: total / count, count: count),
  };
}

/// Every listing of one seller (all statuses), newest first.
Stream<List<Listing>> watchSellerListings(String uid) {
  return nineachFirestore
      .collection('listings')
      .where('sellerId', isEqualTo: uid)
      .snapshots()
      .map((snapshot) {
        final listings = snapshot.docs
            .map((doc) => Listing.fromJson({...doc.data(), 'id': doc.id}))
            .toList();
        listings.sort(
          (a, b) => (b.publishedAt ?? DateTime(0)).compareTo(
            a.publishedAt ?? DateTime(0),
          ),
        );
        return listings;
      });
}

/// Reviews about one seller, newest first.
Stream<List<ProfileReview>> watchSellerReviews(String uid) {
  return nineachFirestore
      .collection('reviews')
      .where('sellerId', isEqualTo: uid)
      .limit(60)
      .snapshots()
      .map((snapshot) {
        final reviews = snapshot.docs
            .map((doc) => reviewFromFirestore(doc.id, doc.data()))
            .toList();
        reviews.sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
        return reviews;
      });
}

/// "4,7"
String frenchRating(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

const _months = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin', //
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// "novembre 2026"
String monthYear(DateTime date) => '${_months[date.month - 1]} ${date.year}';

String firstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
}

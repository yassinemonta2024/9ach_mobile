import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/data/firebase_marketplace_repository.dart';
import 'package:nineach/models/marketplace_models.dart';

/// Read-only presentation data for the profile screen. Nothing here writes to
/// Firestore; it only reads collections the security rules already expose to
/// signed-in members (`publicProfiles`, `listings`, `reviews`).

User? currentFirebaseUserOrNull() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

/// A seller review as shown on a profile.
class ProfileReview {
  const ProfileReview({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.listingId,
    this.createdAt,
  });

  final String id;
  final String authorName;
  final int rating;
  final String comment;
  final String? listingId;
  final DateTime? createdAt;
}

/// Optional public-profile fields that are not part of [UserProfile].
class ProfileDetails {
  const ProfileDetails({this.memberSince, this.bio});

  final DateTime? memberSince;
  final String? bio;

  static const empty = ProfileDetails();
}

ProfileDetails profileDetailsFrom(Map<String, dynamic>? data) {
  final bio = data?['bio'];
  return ProfileDetails(
    memberSince: (data?['createdAt'] as Timestamp?)?.toDate(),
    bio: bio is String && bio.trim().isNotEmpty ? bio.trim() : null,
  );
}

/// Overlays public-profile values on a profile that came from a listing
/// snapshot (which carries no rating or school of its own).
UserProfile mergePublicProfile(UserProfile base, Map<String, dynamic>? data) {
  if (data == null) return base;
  String text(Object? value, String fallback) {
    final text = value is String ? value.trim() : '';
    return text.isEmpty ? fallback : text;
  }

  return UserProfile(
    id: base.id,
    name: text(data['displayName'], base.name),
    initials: base.initials,
    school: text(data['school'], base.school),
    field: text(data['field'], base.field),
    location: text(data['location'], base.location),
    rating: (data['ratingAverage'] as num?)?.toDouble() ?? base.rating,
    reviewCount: (data['reviewCount'] as num?)?.toInt() ?? base.reviewCount,
  );
}

ProfileReview reviewFromFirestore(String id, Map<String, dynamic> data) {
  final author = data['authorName'];
  final comment = data['comment'];
  return ProfileReview(
    id: id,
    authorName: author is String && author.trim().isNotEmpty
        ? author.trim()
        : 'Membre 9ach',
    rating: ((data['rating'] as num?)?.toInt() ?? 0).clamp(0, 5),
    comment: comment is String ? comment.trim() : '',
    listingId: data['listingId'] as String?,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

class ProfileDataSource {
  ProfileDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? nineachFirestore;

  final FirebaseFirestore _firestore;

  Stream<Map<String, dynamic>?> watchPublicProfile(String uid) => _firestore
      .collection('publicProfiles')
      .doc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data());

  /// Every listing of one seller (all statuses), newest first.
  Stream<List<Listing>> watchSellerListings(String uid) => _firestore
      .collection('listings')
      .where('sellerId', isEqualTo: uid)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => listingFromFirestore(doc.id, doc.data()))
                .toList()
              ..sort(
                (a, b) => (b.publishedAt ?? DateTime(0)).compareTo(
                  a.publishedAt ?? DateTime(0),
                ),
              ),
      );

  /// Reviews about one seller, newest first.
  Stream<List<ProfileReview>> watchSellerReviews(String uid) => _firestore
      .collection('reviews')
      .where('sellerId', isEqualTo: uid)
      .limit(60)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => reviewFromFirestore(doc.id, doc.data()))
                .toList()
              ..sort(
                (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
                  a.createdAt ?? DateTime(0),
                ),
              ),
      );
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

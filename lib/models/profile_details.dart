import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nineach/models/user_profile.dart';

/// A seller review as shown on a profile.
class ProfileReview {
  const ProfileReview({
    required this.id,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.listingId,
    this.sellerId,
    this.createdAt,
  });

  final String id;
  final String authorName;
  final int rating;
  final String comment;
  final String? listingId;
  final String? sellerId;
  final DateTime? createdAt;
}

/// Optional public-profile fields that are not part of [UserProfile].
class ProfileDetails {
  const ProfileDetails({this.memberSince, this.bio, this.studyLevel});

  final DateTime? memberSince;
  final String? bio;
  final String? studyLevel;

  static const empty = ProfileDetails();
}

ProfileDetails profileDetailsFrom(Map<String, dynamic>? data) {
  String? optional(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
  return ProfileDetails(
    memberSince: (data?['createdAt'] as Timestamp?)?.toDate(),
    bio: optional(data?['bio']),
    studyLevel: optional(data?['studyLevel']),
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
    photoUrl: text(data['photoUrl'], base.photoUrl),
    phone: text(data['phone'], base.phone),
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
    sellerId: data['sellerId'] as String?,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
  );
}

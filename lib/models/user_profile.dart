class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.initials,
    required this.school,
    required this.field,
    required this.location,
    this.rating = 0,
    this.reviewCount = 0,
    this.photoUrl = '',
    this.phone = '',
  });
  final String id, name, initials, school, field, location;
  final double rating;
  final int reviewCount;

  /// Cloudinary HTTPS URL of the profile photo, '' when none.
  final String photoUrl;

  /// Optional public phone number, '' when not given.
  final String phone;

  UserProfile copyWith({
    String? name,
    String? school,
    String? field,
    String? location,
    double? rating,
    int? reviewCount,
    String? photoUrl,
    String? phone,
  }) => UserProfile(
    id: id,
    name: name ?? this.name,
    initials: name == null ? initials : initialsFor(name),
    school: school ?? this.school,
    field: field ?? this.field,
    location: location ?? this.location,
    rating: rating ?? this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
    photoUrl: photoUrl ?? this.photoUrl,
    phone: phone ?? this.phone,
  );
}

/// "Hana Ben Ali" -> "HB" (used for avatars).
String initialsFor(String name) {
  final words = name.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final letters = words.take(2).map((word) => word[0].toUpperCase()).join();
  return letters.isEmpty ? '9A' : letters;
}

/// Average and number of reviews received by one seller.
class SellerRating {
  const SellerRating({required this.average, required this.count});
  final double average;
  final int count;

  static const none = SellerRating(average: 0, count: 0);
}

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
  });
  final String id, name, initials, school, field, location;
  final double rating;
  final int reviewCount;
}

/// "Hana Ben Ali" -> "HB" (used for avatars).
String initialsFor(String name) {
  final words = name.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final letters = words.take(2).map((word) => word[0].toUpperCase()).join();
  return letters.isEmpty ? '9A' : letters;
}

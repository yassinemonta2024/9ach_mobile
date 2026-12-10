/// A university returned by the public REST API (Chapitre 5 §4).
///
/// Example of one JSON item:
/// ```json
/// { "name": "Université de Tunis", "country": "Tunisia",
///   "web_pages": ["http://www.utunis.rnu.tn/"] }
/// ```
class University {
  final String name;
  final String country;
  final String website;

  University({
    required this.name,
    required this.country,
    required this.website,
  });

  factory University.fromJson(Map<String, dynamic> json) {
    final pages = json['web_pages'] as List? ?? [];
    return University(
      name: json['name'] as String? ?? '',
      country: json['country'] as String? ?? '',
      website: pages.isEmpty ? '' : pages.first as String,
    );
  }
}

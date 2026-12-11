/// Public (state) or private higher-education institution.
enum InstitutionSector { public, private }

/// A Tunisian higher-education institution.
///
/// Built either from the curated catalogue
/// (`lib/data/tunisian_institutions.dart`) or from the public REST API
/// (Chapitre 5 §4). Example of one API JSON item:
/// ```json
/// { "name": "Université de Tunis", "country": "Tunisia",
///   "web_pages": ["http://www.utunis.rnu.tn/"] }
/// ```
///
/// [name] is the exact value saved in a profile (`school`) and on listings
/// (`sellerSchool`); the home filter compares it exactly.
class University {
  const University({
    required this.name,
    required this.country,
    required this.website,
    this.shortName = '',
    this.city = '',
    this.sector = InstitutionSector.public,
  });

  final String name;
  final String country;
  final String website;

  /// Usual acronym (INSAT, ENIT…), '' when there is none.
  final String shortName;
  final String city;
  final InstitutionSector sector;

  /// Short label for compact places such as the home header.
  String get label => shortName.isEmpty ? name : shortName;

  factory University.fromJson(Map<String, dynamic> json) {
    final pages = json['web_pages'] as List? ?? [];
    return University(
      name: json['name'] as String? ?? '',
      country: json['country'] as String? ?? '',
      website: pages.isEmpty ? '' : pages.first as String,
    );
  }
}

// Curated catalogue of Tunisian higher-education institutions.
//
// The public network (the 13 public universities, the ISET network and the
// best-known public schools students name themselves after) plus a selection
// of widely attended private institutions. Each `name` is stored as-is in the
// profile and on listings, so it must never be renamed once released: the
// home filter compares institutions exactly.
import 'package:nineach/models/models.dart';

University _public(String name, {String short = '', required String city}) =>
    University(
      name: name,
      country: 'Tunisia',
      website: '',
      shortName: short,
      city: city,
    );

University _private(String name, {String short = '', required String city}) =>
    University(
      name: name,
      country: 'Tunisia',
      website: '',
      shortName: short,
      city: city,
      sector: InstitutionSector.private,
    );

final List<University> tunisianInstitutions = List.unmodifiable([
  // ---------------------------------------------------- Public universities
  _public('Université de Tunis', city: 'Tunis'),
  _public('Université de Tunis El Manar', city: 'Tunis'),
  _public('Université de Carthage', city: 'Tunis'),
  _public('Université de la Manouba', city: 'Manouba'),
  _public('Université Ezzitouna', city: 'Tunis'),
  _public('Université Virtuelle de Tunis', short: 'UVT', city: 'Tunis'),
  _public('Université de Jendouba', city: 'Jendouba'),
  _public('Université de Sousse', city: 'Sousse'),
  _public('Université de Monastir', city: 'Monastir'),
  _public('Université de Kairouan', city: 'Kairouan'),
  _public('Université de Sfax', city: 'Sfax'),
  _public('Université de Gabès', city: 'Gabès'),
  _public('Université de Gafsa', city: 'Gafsa'),
  _public(
    'Instituts Supérieurs des Études Technologiques',
    short: 'ISET',
    city: 'Toute la Tunisie',
  ),
  // ------------------------------------------------- Public schools & faculties
  _public(
    'École Nationale d’Ingénieurs de Tunis',
    short: 'ENIT',
    city: 'Tunis',
  ),
  _public(
    'Institut National des Sciences Appliquées et de Technologie',
    short: 'INSAT',
    city: 'Tunis',
  ),
  _public(
    'École Nationale des Sciences de l’Informatique',
    short: 'ENSI',
    city: 'Manouba',
  ),
  _public(
    'École Supérieure des Communications de Tunis',
    short: 'Sup’Com',
    city: 'Ariana',
  ),
  _public('École Polytechnique de Tunisie', short: 'EPT', city: 'La Marsa'),
  _public('Faculté des Sciences de Tunis', short: 'FST', city: 'Tunis'),
  _public('Faculté de Médecine de Tunis', short: 'FMT', city: 'Tunis'),
  _public(
    'Faculté des Sciences Économiques et de Gestion de Tunis',
    short: 'FSEGT',
    city: 'Tunis',
  ),
  _public('Institut Supérieur d’Informatique', short: 'ISI', city: 'Ariana'),
  _public(
    'Institut des Hautes Études Commerciales de Carthage',
    short: 'IHEC',
    city: 'Carthage',
  ),
  _public(
    'Institut Supérieur de Gestion de Tunis',
    short: 'ISG',
    city: 'Tunis',
  ),
  _public('Tunis Business School', short: 'TBS', city: 'Ben Arous'),
  _public(
    'École Supérieure de Commerce de Tunis',
    short: 'ESCT',
    city: 'Manouba',
  ),
  _public(
    'École Nationale d’Ingénieurs de Sousse',
    short: 'ENISo',
    city: 'Sousse',
  ),
  _public(
    'École Nationale d’Ingénieurs de Monastir',
    short: 'ENIM',
    city: 'Monastir',
  ),
  _public('École Nationale d’Ingénieurs de Sfax', short: 'ENIS', city: 'Sfax'),
  // ----------------------------------------------------- Private institutions
  _private(
    'École Supérieure Privée d’Ingénierie et de Technologies',
    short: 'ESPRIT',
    city: 'Ariana',
  ),
  _private('Université Centrale', city: 'Tunis'),
  _private('Université Libre de Tunis', short: 'ULT', city: 'Tunis'),
  _private('South Mediterranean University', short: 'SMU', city: 'Tunis'),
  _private('Université Paris-Dauphine Tunis', city: 'Tunis'),
  _private('Université Internationale de Tunis', short: 'UIT', city: 'Tunis'),
  _private('Université Arabe des Sciences', short: 'UAS', city: 'Tunis'),
  _private('TEK-UP University', city: 'Ariana'),
  _private('Université Privée de Sfax', short: 'UPS', city: 'Sfax'),
  _private('Institut International de Technologie', short: 'IIT', city: 'Sfax'),
]);

/// The catalogue, as a Future so the picker keeps its FutureBuilder
/// (loading / error / data) whatever the source.
Future<List<University>> loadTunisianInstitutions() async =>
    tunisianInstitutions;

/// The catalogue entry whose name is exactly [name], or null (a name typed by
/// hand, or an older profile).
University? institutionNamed(String name) {
  for (final institution in tunisianInstitutions) {
    if (institution.name == name) return institution;
  }
  return null;
}

/// Case- and accent-insensitive match on the name, acronym or city.
bool institutionMatches(University institution, String query) {
  final needle = foldAccents(query.trim());
  if (needle.isEmpty) return true;
  return foldAccents(
    '${institution.name} ${institution.shortName} ${institution.city}',
  ).contains(needle);
}

/// "École Supérieure" -> "ecole superieure", "Sup’Com" -> "sup'com".
String foldAccents(String value) {
  const replacements = {
    'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', //
    'ê': 'e', 'ë': 'e', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u',
    'û': 'u', 'ü': 'u', '’': "'",
  };
  return value
      .toLowerCase()
      .split('')
      .map((char) => replacements[char] ?? char)
      .join();
}

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:nineach/models/models.dart';

/// REST API call (Chapitre 5 §3 and §5): GET the list of Tunisian
/// universities and turn the JSON into a list of [University].
///
/// Public test API, no key needed:
/// http://universities.hipolabs.com/search?country=Tunisia
///
/// [client] can be replaced by a fake one in tests; the app uses the default.
Future<List<University>> fetchUniversities({http.Client? client}) async {
  final url = Uri.parse(
    'http://universities.hipolabs.com/search?country=Tunisia',
  );

  // 1. Send the GET request and wait for the answer (max 15 seconds).
  final response = await (client ?? http.Client())
      .get(url)
      .timeout(const Duration(seconds: 15));

  // 2. Check the HTTP status code (200 = OK).
  if (response.statusCode == 200) {
    // 3. JSON text -> Dart List, then 4. each item -> University.
    // utf8.decode(bodyBytes) instead of response.body: this server does not
    // say its charset, and response.body would break accents (« Université »).
    final List data = jsonDecode(utf8.decode(response.bodyBytes));
    final universities = data
        .map((item) => University.fromJson(item))
        .where((university) => university.name.isNotEmpty)
        .toList();
    universities.sort((a, b) => a.name.compareTo(b.name));
    return universities;
  } else {
    throw Exception('Erreur ${response.statusCode} : liste indisponible');
  }
}

import 'package:flutter_test/flutter_test.dart';

import 'package:nineach/data/tunisian_institutions.dart';
import 'package:nineach/models/models.dart';

void main() {
  test('names are unique, non-empty and fit the 120-character rule', () {
    final names = tunisianInstitutions.map((u) => u.name).toList();
    expect(names.toSet().length, names.length);
    for (final name in names) {
      expect(name.trim(), name);
      expect(name, isNotEmpty);
      expect(name.length, lessThanOrEqualTo(120));
    }
  });

  test('covers the 13 public universities and some private ones', () {
    const publicUniversities = [
      'Université de Tunis',
      'Université de Tunis El Manar',
      'Université de Carthage',
      'Université de la Manouba',
      'Université Ezzitouna',
      'Université Virtuelle de Tunis',
      'Université de Jendouba',
      'Université de Sousse',
      'Université de Monastir',
      'Université de Kairouan',
      'Université de Sfax',
      'Université de Gabès',
      'Université de Gafsa',
    ];
    for (final name in publicUniversities) {
      expect(
        institutionNamed(name)?.sector,
        InstitutionSector.public,
        reason: name,
      );
    }
    expect(
      tunisianInstitutions.where((u) => u.sector == InstitutionSector.private),
      isNotEmpty,
    );
  });

  test('institutionNamed is exact', () {
    expect(institutionNamed('Université de Sfax'), isNotNull);
    expect(institutionNamed('université de sfax'), isNull);
    expect(institutionNamed('Université de Sfax '), isNull);
  });

  test('search ignores case and accents and matches acronyms and cities', () {
    University find(String name) => institutionNamed(name)!;
    expect(institutionMatches(find('Université de Gabès'), 'GABES'), isTrue);
    expect(
      institutionMatches(
        find('Institut National des Sciences Appliquées et de Technologie'),
        'insat',
      ),
      isTrue,
    );
    expect(institutionMatches(find('Université de Sfax'), 'sfax'), isTrue);
    expect(institutionMatches(find('Université de Sfax'), 'sousse'), isFalse);
    expect(institutionMatches(find('Université de Sfax'), '  '), isTrue);
  });
}

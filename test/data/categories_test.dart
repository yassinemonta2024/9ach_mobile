import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/categories.dart';

void main() {
  test(
    'fallback categories include the categories named in the brief',
    () async {
      final categories = await watchActiveCategories().first;

      expect(
        categories.map((category) => category.name),
        containsAll([
          'Livres',
          'Tech',
          'Mode',
          'Logement',
          'Fournitures',
          'Autres',
          'Mobilité',
          'Sport & loisirs',
          'Jeux & consoles',
          'Beauté & soins',
          'Maison & cuisine',
        ]),
      );
    },
  );
}

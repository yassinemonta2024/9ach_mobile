import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/core/firebase/user_profile_input.dart';

void main() {
  group('UserProfileInput', () {
    test('normalizes the profile fields before they reach Firestore', () {
      const input = UserProfileInput(
        displayName: '  Yassine Saidi  ',
        school: '  Universite de Tunis ',
        field: ' Informatique  ',
      );

      expect(
        input.toFirestore(),
        {
          'displayName': 'Yassine Saidi',
          'school': 'Universite de Tunis',
          'field': 'Informatique',
        },
      );
    });

    test('rejects an empty required field', () {
      const input = UserProfileInput(
        displayName: 'Yassine Saidi',
        school: ' ',
        field: 'Informatique',
      );

      expect(input.validationError, 'school is required.');
    });

    test('rejects a display name longer than 80 characters', () {
      final input = UserProfileInput(
        displayName: 'a' * 81,
        school: 'Universite de Tunis',
        field: 'Informatique',
      );

      expect(input.validationError, 'displayName must be at most 80 characters.');
    });
  });
}

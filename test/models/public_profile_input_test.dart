import 'package:flutter_test/flutter_test.dart';

import 'package:nineach/models/models.dart';

void main() {
  PublicProfileInput input({
    String studyLevel = '',
    String bio = '',
    String photoUrl = '',
    String phone = '',
  }) => PublicProfileInput(
    displayName: ' Hana Ben Ali ',
    school: 'Université de Sfax',
    field: 'Droit',
    location: 'Sfax',
    studyLevel: studyLevel,
    bio: bio,
    photoUrl: photoUrl,
    phone: phone,
  );

  test('study level, bio, photo and phone are optional', () {
    expect(input().validationError, isNull);
    expect(input().toFirestore(), {
      'displayName': 'Hana Ben Ali',
      'school': 'Université de Sfax',
      'field': 'Droit',
      'location': 'Sfax',
      'studyLevel': '',
      'bio': '',
      'photoUrl': '',
      'phone': '',
    });
  });

  test('phone accepts Tunisian numbers and stores one format', () {
    for (final typed in [
      '22123456',
      '22 123 456',
      '+216 22 123 456',
      '0021622123456',
      '22.123.456',
    ]) {
      expect(input(phone: typed).validationError, isNull, reason: typed);
      expect(input(phone: typed).toFirestore()['phone'], '+216 22 123 456');
    }
    for (final typed in ['1234567', '123456789', '12345678', 'abc']) {
      expect(input(phone: typed).validationError, isNotNull, reason: typed);
    }
  });

  test('photo must be a Cloudinary HTTPS URL', () {
    const url = 'https://res.cloudinary.com/mvck517c/image/upload/v1/a.jpg';
    expect(input(photoUrl: url).validationError, isNull);
    expect(input(photoUrl: url).toFirestore()['photoUrl'], url);
    expect(
      input(photoUrl: 'https://evil.example/a.jpg').validationError,
      isNotNull,
    );
  });

  test('study level must come from the list', () {
    expect(input(studyLevel: 'Master 1').validationError, isNull);
    expect(input(studyLevel: 'Bac+12').validationError, isNotNull);
  });

  test('bio is limited to 80 characters after trimming', () {
    expect(input(bio: 'a' * 80).validationError, isNull);
    expect(input(bio: '  ${'a' * 80}  ').validationError, isNull);
    expect(input(bio: 'a' * 81).validationError, isNotNull);
  });

  test('required fields are reported in French', () {
    const empty = PublicProfileInput(
      displayName: 'Hana',
      school: ' ',
      field: 'Droit',
      location: 'Sfax',
    );
    expect(empty.validationError, 'L’établissement est obligatoire.');
    expect(empty.toFirestore, throwsArgumentError);
  });
}

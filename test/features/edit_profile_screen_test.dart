import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/models/models.dart';

void main() {
  Future<void> openEditor(
    WidgetTester tester, {
    required Map<String, dynamic> profile,
    required void Function(PublicProfileInput) onSave,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditProfileScreen(
                  loadProfile: () async => profile,
                  saveProfile: (input) async => onSave(input),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('saves study level and bio with the chosen institution', (
    tester,
  ) async {
    PublicProfileInput? saved;
    await openEditor(
      tester,
      profile: {
        'displayName': 'Hana Ben Ali',
        'school': 'Université de Sfax',
        'field': 'Droit',
        'location': 'Sfax',
      },
      onSave: (input) => saved = input,
    );

    // The known institution shows its details under the field.
    expect(find.text('Université de Sfax'), findsOneWidget);
    expect(find.text('Sfax · Public'), findsOneWidget);

    await tester.tap(find.text('Master 1'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Présentation (facultatif)'),
      'Je vends mes codes annotés.',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.school, 'Université de Sfax');
    expect(saved!.studyLevel, 'Master 1');
    expect(saved!.bio, 'Je vends mes codes annotés.');
    expect(find.byType(EditProfileScreen), findsNothing);
  });

  testWidgets('tapping the selected level again clears it', (tester) async {
    PublicProfileInput? saved;
    await openEditor(
      tester,
      profile: {
        'displayName': 'Adem',
        'school': 'INSAT Tunis (saisi)',
        'field': 'Génie logiciel',
        'location': 'Tunis',
        'studyLevel': 'Licence 2',
        'bio': 'Bonjour',
      },
      onSave: (input) => saved = input,
    );
    expect(find.text('Saisi à la main'), findsOneWidget);

    await tester.tap(find.text('Licence 2'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(saved!.studyLevel, '');
    expect(saved!.bio, 'Bonjour');
  });

  testWidgets('keeps the photo and validates the phone number', (
    tester,
  ) async {
    PublicProfileInput? saved;
    const photo = 'https://res.cloudinary.com/mvck517c/image/upload/me.jpg';
    await openEditor(
      tester,
      profile: {
        'displayName': 'Hana Ben Ali',
        'school': 'Université de Sfax',
        'field': 'Droit',
        'location': 'Sfax',
        'photoUrl': photo,
      },
      onSave: (input) => saved = input,
    );
    expect(find.text('Changer la photo'), findsOneWidget);

    final phone = find.widgetWithText(TextFormField, 'Téléphone (facultatif)');
    await tester.scrollUntilVisible(
      phone,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(phone, '123');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('8 chiffres tunisiens, ex. 22 123 456.'), findsOneWidget);
    expect(saved, isNull);

    await tester.enterText(phone, '22 123 456');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(saved!.photoUrl, photo);
    expect(saved!.toFirestore()['phone'], '+216 22 123 456');
  });

  testWidgets('an empty institution blocks saving', (tester) async {
    var saves = 0;
    await openEditor(
      tester,
      profile: {
        'displayName': 'Adem',
        'field': 'Génie logiciel',
        'location': 'Tunis',
      },
      onSave: (_) => saves++,
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Choisis ton établissement.'), findsOneWidget);
    expect(saves, 0);
  });
}

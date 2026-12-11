import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nineach/data/university_api.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/models/models.dart';

/// Pushes [picker] from a button and returns a getter for the popped value.
Future<String? Function()> openPicker(
  WidgetTester tester,
  UniversityPickerScreen picker,
) async {
  String? chosen;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            chosen = await Navigator.push<String>(
              context,
              MaterialPageRoute(builder: (_) => picker),
            );
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return () => chosen;
}

void main() {
  test('University.fromJson reads name, country and first web page', () {
    final university = University.fromJson({
      'name': 'Université de Tunis',
      'country': 'Tunisia',
      'web_pages': ['http://www.utunis.rnu.tn/'],
    });
    expect(university.name, 'Université de Tunis');
    expect(university.website, 'http://www.utunis.rnu.tn/');
  });

  test(
    'fetchUniversities decodes a 200 answer, keeps accents, sorts',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.queryParameters['country'], 'Tunisia');
        // Sent as raw UTF-8 bytes with no charset, like the real server.
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {'name': 'Université de Tunis', 'country': 'Tunisia'},
              {'name': 'INSAT', 'country': 'Tunisia'},
            ]),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final universities = await fetchUniversities(client: client);
      expect(universities.map((u) => u.name), ['INSAT', 'Université de Tunis']);
    },
  );

  test('fetchUniversities throws when the server answers an error', () {
    final client = MockClient((_) async => http.Response('', 500));
    expect(fetchUniversities(client: client), throwsException);
  });

  testWidgets('picker shows the error, retries, then returns the choice', (
    tester,
  ) async {
    var calls = 0;
    Future<List<University>> load() async {
      calls++;
      if (calls == 1) throw Exception('offline');
      return [University(name: 'INSAT', country: 'Tunisia', website: '')];
    }

    final chosen = await openPicker(
      tester,
      UniversityPickerScreen(loadUniversities: load),
    );
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('INSAT'), findsOneWidget);

    await tester.tap(find.text('INSAT'));
    await tester.pumpAndSettle();
    expect(chosen(), 'INSAT');
  });

  testWidgets('default catalogue: grouped, searchable, returns exact name', (
    tester,
  ) async {
    final chosen = await openPicker(tester, const UniversityPickerScreen());
    expect(find.text('PUBLIC · 30'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'esprit');
    await tester.pumpAndSettle();
    expect(find.textContaining('PUBLIC'), findsNothing);
    expect(find.text('PRIVÉ · 1'), findsOneWidget);

    await tester.tap(
      find.text('École Supérieure Privée d’Ingénierie et de Technologies'),
    );
    await tester.pumpAndSettle();
    expect(
      chosen(),
      'École Supérieure Privée d’Ingénierie et de Technologies',
    );
  });

  testWidgets('allowAll marks the current choice and returns "" for all', (
    tester,
  ) async {
    final chosen = await openPicker(
      tester,
      const UniversityPickerScreen(
        allowAll: true,
        selected: 'Université de Sfax',
      ),
    );
    final list = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Université de Sfax'),
      200,
      scrollable: list,
    );
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Tous les établissements'),
      -200,
      scrollable: list,
    );
    await tester.tap(find.text('Tous les établissements'));
    await tester.pumpAndSettle();
    expect(chosen(), '');
  });

  testWidgets('allowCustom lets the student type an unlisted institution', (
    tester,
  ) async {
    final chosen = await openPicker(
      tester,
      const UniversityPickerScreen(allowCustom: true),
    );

    await tester.enterText(find.byType(TextField), 'zzz introuvable');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saisir mon établissement'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '  ISET Rades  ');
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    expect(chosen(), 'ISET Rades');
  });
}

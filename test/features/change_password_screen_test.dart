import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nineach/features/settings/change_password_screen.dart';

void main() {
  testWidgets('checks the new password before changing it', (tester) async {
    final calls = <(String, String)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ChangePasswordScreen(
          change: ({required currentPassword, required newPassword}) async =>
              calls.add((currentPassword, newPassword)),
        ),
      ),
    );
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'ancien123');
    await tester.enterText(fields.at(1), 'abc');
    await tester.enterText(fields.at(2), 'abd');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('6 caractères minimum'), findsOneWidget);
    expect(
      find.text('Les deux mots de passe ne correspondent pas'),
      findsOneWidget,
    );
    expect(calls, isEmpty);

    await tester.enterText(fields.at(1), 'nouveau456');
    await tester.enterText(fields.at(2), 'nouveau456');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(calls, [('ancien123', 'nouveau456')]);
  });
}

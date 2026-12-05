import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

void main() {
  testWidgets('feedback gives success and failure distinct accessible states', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () => showActionFeedback(
                    context,
                    message: 'Annonce publiée.',
                    tone: ActionFeedbackTone.success,
                  ),
                  child: const Text('Succès'),
                ),
                TextButton(
                  onPressed: () => showActionFeedback(
                    context,
                    message: 'Connexion impossible.',
                    tone: ActionFeedbackTone.error,
                  ),
                  child: const Text('Erreur'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Succès'));
    await tester.pump();
    expect(find.text('Annonce publiée.'), findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
      AppColors.greenDark,
    );

    await tester.tap(find.text('Erreur'));
    await tester.pump();
    expect(find.text('Connexion impossible.'), findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
      const Color(0xFFB42318),
    );
  });
}

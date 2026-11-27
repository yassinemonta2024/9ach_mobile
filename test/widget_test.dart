import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/app.dart';
import 'package:nineach/state/app_controller.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows the student marketplace onboarding', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(),
        child: const NineachApp(),
      ),
    );

    expect(find.text('Les bonnes affaires, à deux pas.'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
  });
}

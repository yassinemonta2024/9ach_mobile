import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/app.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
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

  testWidgets('opens a listing card from the product shelf', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(),
        child: MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 220,
              height: 360,
              child: ListingCard(
                item: MockMarketplaceRepository.listings.first,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();

    expect(find.text('Annonce'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/app.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/state/app_controller.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows the redesigned marketplace onboarding', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(),
        child: const NineachApp(),
      ),
    );

    expect(
      find.text('TROUVE LES\nMEILLEURES\nAFFAIRES PRES\nDE TOI'),
      findsOneWidget,
    );
    expect(find.text('COMMENCER'), findsOneWidget);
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
              child: ReferenceListingCard(
                item: MockMarketplaceRepository.listings.first,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();

    expect(find.text('DETAILS DU PRODUIT'), findsOneWidget);
  });

  testWidgets('shows category-first search before displaying results', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(),
        child: const MaterialApp(home: SearchScreen()),
      ),
    );

    expect(find.text('PARCOURIR PAR CATEGORIE'), findsOneWidget);
    expect(find.text('Livres'), findsWidgets);
    expect(find.text('Tech'), findsWidgets);
    expect(find.text('Recent'), findsOneWidget);

    await tester.tap(find.text('Tech').first);
    await tester.pumpAndSettle();

    expect(find.text('Laptop 14 pouces + sac'), findsOneWidget);
  });

  testWidgets('shows the one-page professional listing composer', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppController(),
        child: const MaterialApp(home: CreateListingScreen()),
      ),
    );

    expect(find.text('NOUVELLE ANNONCE'), findsOneWidget);
    expect(find.text('PHOTOS'), findsOneWidget);
    expect(find.text('LES ESSENTIELS'), findsOneWidget);
  });
}

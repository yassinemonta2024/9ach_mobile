import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:nineach/app.dart';
import 'package:nineach/core/theme/app_theme.dart';

import '../support/test_data.dart';

import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/auth/reset_password_screen.dart';
import 'package:nineach/features/messages/messages_screen.dart';
import 'package:nineach/features/search/search_screen.dart';
import 'package:nineach/features/listings/create_listing_screen.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';
import 'package:nineach/shared/widgets/listing_card.dart';
import 'package:nineach/state/app_controller.dart';

Widget _wrap(Widget home, {AppController? controller}) =>
    ChangeNotifierProvider(
      create: (_) => controller ?? testController(),
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  // Settings are saved with shared_preferences: use an empty fake store.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('auth', () {
    testWidgets('onboarding leads to the login screen', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppController(),
          child: const NineachApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('TROUVE LES\nMEILLEURES\nAFFAIRES PRÈS\nDE TOI'),
        findsOneWidget,
      );
      await tester.tap(find.text('COMMENCER'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Bon retour 👋'), findsOneWidget);
    });

    testWidgets('password visibility toggles', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();

      EditableText password() =>
          tester.widget<EditableText>(find.byType(EditableText).at(1));
      expect(password().obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher le mot de passe'));
      await tester.pumpAndSettle();
      expect(password().obscureText, isFalse);
    });

    testWidgets('reset password shows a confirmation and goes back', (
      tester,
    ) async {
      _phoneSize(tester);
      String? sentTo;
      await tester.pumpWidget(_wrap(const LoginScreen()));
      await tester.pumpAndSettle();
      // Open the reset screen with a fake sender instead of Firebase.
      Navigator.of(tester.element(find.byType(LoginScreen))).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ResetScreen(sendReset: (email) async => sentTo = email),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'hana@univ.tn');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();

      expect(sentTo, 'hana@univ.tn');
      expect(find.bySemanticsLabel('Vérifie ta boîte mail'), findsOneWidget);
      await tester.tap(find.text('Retour à la connexion'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Bon retour 👋'), findsOneWidget);
    });
  });

  testWidgets('search opened from home has a working back button', (
    tester,
  ) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Que cherches-tu ?'));
    await tester.pumpAndSettle();
    expect(find.text('Recherche'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Recherche'), findsNothing);
    expect(find.text('Que cherches-tu ?'), findsOneWidget);
  });

  testWidgets('opens a listing card from the product shelf', (tester) async {
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          body: SizedBox(
            width: 220,
            height: 360,
            child: ListingCard(item: TestData.listings.first),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();

    expect(find.text('Faire une offre'), findsOneWidget);
    expect(find.text('Hana Ben Ali'), findsOneWidget);
  });

  testWidgets('explore home renders and the seller card opens', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    expect(find.text('Que cherches-tu ?'), findsOneWidget);
    expect(find.text('Explorer'), findsOneWidget);

    await tester.tap(find.text('Calculatrice scientifique'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(195, 600), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hana Ben Ali'));
    await tester.pumpAndSettle();

    expect(find.text('Annonces'), findsOneWidget);
    expect(find.text('Avis'), findsOneWidget);
  });

  testWidgets('switching tabs animates and keeps the selected tab', (
    tester,
  ) async {
    _phoneSize(tester);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Messages'));
    await tester.pump(); // starts the ticker
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-transition: the tab body is partially faded.
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(IndexedStack),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();

    expect(find.text('Connecte-toi'), findsOneWidget);
  });

  testWidgets('messages ask to log in when nobody is connected', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MessagesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Connecte-toi'), findsOneWidget);
  });

  testWidgets('shows category-first search before displaying results', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const SearchScreen()));

    expect(find.text('Parcourir par catégorie'), findsOneWidget);
    expect(find.text('Livres'), findsWidgets);
    expect(find.text('Tech'), findsWidgets);
    expect(find.text('Mobilité'), findsOneWidget);

    await tester.tap(find.text('Tech').first);
    await tester.pumpAndSettle();

    expect(find.text('Laptop 14 pouces + sac'), findsOneWidget);
  });

  testWidgets('keeps browse-category cards in two columns in a narrow pane', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(760, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(const Center(child: SizedBox(width: 360, child: SearchScreen()))),
    );
    await tester.pumpAndSettle();

    final card = find
        .ancestor(of: find.text('Livres').last, matching: find.byType(Ink))
        .first;
    expect(tester.getSize(card).width, lessThanOrEqualTo(160));
  });

  testWidgets('shows the one-page professional listing composer', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const CreateListingScreen()));

    expect(find.text('NOUVELLE ANNONCE'), findsOneWidget);
    expect(find.text('PHOTOS'), findsOneWidget);
    expect(find.text('LES ESSENTIELS'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Ajouter des photos'));
    await tester.pumpAndSettle();
    expect(find.text('Prendre une photo'), findsOneWidget);
    expect(find.text('Choisir dans la galerie'), findsOneWidget);
    expect(find.textContaining('5 restantes'), findsOneWidget);
    Navigator.of(tester.element(find.text('Prendre une photo'))).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('ENREGISTRER EN BROUILLON'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ENREGISTRER EN BROUILLON'), findsOneWidget);
  });
}

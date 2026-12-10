import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';

import '../support/test_data.dart';

import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';

Widget _wrap(Widget home, {double textScale = 1}) => ChangeNotifierProvider(
  create: (_) => testController(),
  child: MaterialApp(
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  ),
);

final _vertical = find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

void _size(WidgetTester tester, double width, [double height = 844]) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  // Settings are saved with shared_preferences: use an empty fake store.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('owner profile shows identity, actions, tabs and shortcuts', (
    tester,
  ) async {
    _size(tester, 390);
    await tester.pumpWidget(
      _wrap(const ProfilePage(user: TestData.me, mine: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Yassine Saidi'), findsOneWidget);
    expect(find.text('Informatique · Université de Tunis'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^4,8 sur 5, 14 avis')),
      findsOneWidget,
    );
    expect(find.text('Modifier le profil'), findsOneWidget);
    expect(find.text('Partager'), findsOneWidget);
    for (final tab in ['Aperçu', 'Annonces', 'Avis', 'À propos']) {
      expect(find.widgetWithText(Tab, tab), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text('Raccourcis'),
      200,
      scrollable: _vertical,
    );
    await tester.scrollUntilVisible(
      find.text('Offres reçues'),
      200,
      scrollable: _vertical,
    );
    expect(find.text('Mes annonces'), findsOneWidget);
    expect(find.text('Offres reçues'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Annonces de Yassine'),
      200,
      scrollable: _vertical,
    );
    expect(find.text('Brouillons'), findsOneWidget);
  });

  testWidgets('public profile hides owner-only controls', (tester) async {
    _size(tester, 390);
    await tester.pumpWidget(_wrap(const ProfilePage(user: TestData.hana)));
    await tester.pumpAndSettle();

    expect(find.text('Contacter'), findsOneWidget);
    expect(find.text('Modifier le profil'), findsNothing);
    expect(find.text('Raccourcis'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Annonces de Hana'),
      200,
      scrollable: _vertical,
    );
    expect(find.text('Disponibles'), findsOneWidget);
    expect(find.text('Brouillons'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Calculatrice scientifique'),
      200,
      scrollable: _vertical,
    );
  });

  testWidgets('tabs switch between listings, reviews and about', (
    tester,
  ) async {
    _size(tester, 390);
    await tester.pumpWidget(
      _wrap(const ProfilePage(user: TestData.me, mine: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(Tab, 'Annonces'));
    await tester.pumpAndSettle();
    expect(find.text('Rechercher dans les annonces'), findsOneWidget);
    expect(find.text('Actives'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Avis'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun avis pour le moment.'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'À propos'));
    await tester.pumpAndSettle();
    // No bio written: no invented "Présentation" text.
    expect(find.text('Présentation'), findsNothing);
    expect(find.text('Études'), findsOneWidget);
  });

  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3), (430.0, 1.3)]) {
    testWidgets('lays out without overflow at ${width}px, text ×$scale', (
      tester,
    ) async {
      _size(tester, width, 900);
      await tester.pumpWidget(
        _wrap(
          const ProfilePage(user: TestData.me, mine: true),
          textScale: scale,
        ),
      );
      await tester.pumpAndSettle();
      // Scroll through the whole overview; any RenderFlex overflow fails.
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(Tab, 'Annonces'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shell navigation keeps the five destinations', (tester) async {
    _size(tester, 390);
    await tester.pumpWidget(_wrap(const MarketplaceShell()));
    await tester.pumpAndSettle();

    for (final label in [
      'Explorer',
      'Activité',
      'Vendre',
      'Messages',
      'Profil',
    ]) {
      expect(find.bySemanticsLabel(label), findsWidgets);
    }
    await tester.tap(find.bySemanticsLabel('Profil'));
    await tester.pumpAndSettle();
    // Nobody is logged in during widget tests.
    expect(find.text('Connecte-toi pour voir ton profil'), findsOneWidget);
  });
}

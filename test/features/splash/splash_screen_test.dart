import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:nineach/features/onboarding/onboarding_screen.dart';
import 'package:nineach/features/splash/splash_screen.dart';
import 'package:nineach/state/app_controller.dart';

Widget _app({bool reduceMotion = false, Future<void>? startup}) =>
    ChangeNotifierProvider(
      create: (_) => AppController(),
      child: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: reduceMotion,
        ),
        child: MaterialApp(home: SplashScreen(startup: startup)),
      ),
    );

/// Pumps 60 fps frames, like a device, for [ms] milliseconds.
Future<void> _frames(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Finder get _logo => find.bySemanticsLabel('9ach! student marketplace');

void main() {
  // Settings are saved with shared_preferences: use an empty fake store.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('plays once, then opens the signed-out destination by 2.5 s', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await _frames(tester, 1200);
    expect(_logo, findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    // Mounted underneath during the hold, before the splash is gone.
    await _frames(tester, 1080);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(_logo, findsOneWidget);

    // Whole launch finished within 2.5 s plus a frame or two.
    await _frames(tester, 260);
    expect(_logo, findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('holds the complete logo until startup work finishes', (
    tester,
  ) async {
    final startup = Completer<void>();
    await tester.pumpWidget(_app(startup: startup.future));
    await tester.pump(const Duration(seconds: 4));
    expect(_logo, findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    startup.complete();
    await tester.pumpAndSettle();
    expect(_logo, findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('reduced motion shows a static logo briefly, without delay', (
    tester,
  ) async {
    await tester.pumpWidget(_app(reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_logo, findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(_logo, findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}

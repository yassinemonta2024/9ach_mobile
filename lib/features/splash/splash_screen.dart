import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/onboarding/onboarding_screen.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';
import 'package:nineach/features/splash/brand_mark_animation.dart';
import 'package:nineach/features/splash/splash_destination.dart';
import 'package:nineach/state/app_controller.dart';

/// First screen of the app. It does two jobs at the same time:
///
///   A. play the logo animation (about 2.2 seconds);
///   B. prepare the app: wait for Firebase, check if someone is logged in,
///      and choose the next screen.
///
/// When both jobs are finished, it replaces itself with the next screen
/// (Chapitre 4: Navigator.pushReplacement — the user cannot go "back" to it).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.startup});

  /// Firebase starting up (created in main.dart). We wait for it in job B.
  final Future<void>? startup;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// Drives the logo drawing: its value goes from 0 to [_logoComplete].
  late final AnimationController _logo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  );

  /// Position in the animation where the whole logo is visible (2.2 s).
  static final double _logoComplete = SplashTimeline.fraction(
    SplashTimeline.hold,
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _logo.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    // Job B starts first and keeps running in the background…
    final nextScreenFuture = _chooseNextScreen();

    // …while job A plays the animation.
    final reduceMotion = await _playLogo();

    // Wait for job B too (the full logo stays on screen if it is slower).
    final nextScreen = await nextScreenFuture;
    if (!mounted) return;

    // Open the next screen with a short fade, and remove the splash.
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        pageBuilder: (context, animation, _) => nextScreen,
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  /// Job A. Returns true when the phone asks for no animations.
  Future<bool> _playLogo() async {
    // Wait one frame: the screen must be built before we can read
    // MediaQuery (the phone's accessibility settings).
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return true;
    precacheBrandMark(context); // start loading the logo images (no wait)

    if (MediaQuery.disableAnimationsOf(context)) {
      // "Remove animations" is on: show the full logo, still, for 0.6 s.
      _logo.value = _logoComplete;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return true;
    }
    await _logo.animateTo(_logoComplete);
    return false;
  }

  /// Job B. Decides which screen comes after the splash.
  Future<Widget> _chooseNextScreen() async {
    // 1. Wait until Firebase is ready. If it fails (no Internet, tests),
    //    continue anyway: the login screen will show the problem.
    try {
      await widget.startup;
    } catch (_) {}

    // 2. Read the settings saved on the phone (theme, onboarding seen…).
    if (!mounted) return const SizedBox.shrink();
    final app = context.read<AppController>();
    await app.loadSettings();

    // 3. Is someone still logged in from last time? If yes, start loading
    //    the listings now, during the animation.
    final signedIn = await _isSignedIn();
    if (!mounted) return const SizedBox.shrink();
    if (signedIn) app.startFirestoreStreams();

    // 4. Choose the screen (the rule is in splash_destination.dart).
    final destination = resolveSplashDestination(
      onboardingDone: app.onboardingDone,
      signedIn: signedIn,
    );
    switch (destination) {
      case SplashDestination.marketplace:
        return const MarketplaceShell();
      case SplashDestination.login:
        return const LoginScreen();
      case SplashDestination.onboarding:
        return const OnboardingScreen();
    }
  }

  /// Firebase remembers the login between launches. Reading it can take a
  /// moment, so we wait at most 1.5 s.
  Future<bool> _isSignedIn() async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser != null) return true;
      final user = await auth.authStateChanges().first.timeout(
        const Duration(milliseconds: 1500),
      );
      return user != null;
    } catch (_) {
      return false; // Firebase not started (tests) or too slow.
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark status-bar icons, because the splash is always white.
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          // AnimatedBuilder redraws the logo every time _logo changes.
          child: AnimatedBuilder(
            animation: _logo,
            builder: (context, _) => Semantics(
              image: true,
              label: '9ach! student marketplace',
              child: NineachBrandMark(progress: _logo.value),
            ),
          ),
        ),
      ),
    );
  }
}

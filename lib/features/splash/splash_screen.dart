import 'dart:async';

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

/// Launch gate shown once per cold start.
///
/// It plays the brand animation while startup work runs in parallel
/// (Firebase initialisation, restoring the auth session, opening the
/// catalogue stream). The destination screen is mounted underneath during the
/// final hold so it is already laid out when the splash fades away; the
/// splash is then removed entirely.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.startup});

  /// Work that must finish before any Firebase-backed screen is shown,
  /// typically `Firebase.initializeApp`. Null means nothing to wait for.
  final Future<void>? startup;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  /// Minimum on-screen time when motion is reduced: long enough to register
  /// the brand, short enough not to delay startup.
  static const _reducedMotionHold = Duration(milliseconds: 600);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2500),
  );
  final _clock = Stopwatch()..start();
  bool _started = false;
  Widget? _destination;
  bool _splashVisible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(precacheBrandMark(context));
    unawaited(_run(reduceMotion: MediaQuery.disableAnimationsOf(context)));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run({required bool reduceMotion}) async {
    final ready = _prepareDestination();

    if (reduceMotion) {
      // Static complete logo, no movement, no fade.
      _controller.value = SplashTimeline.fraction(SplashTimeline.hold);
      final page = await ready;
      final remaining = _reducedMotionHold - _clock.elapsed;
      if (remaining > Duration.zero) await Future<void>.delayed(remaining);
      if (!mounted) return;
      setState(() {
        _destination = page;
        _splashVisible = false;
      });
      return;
    }

    // Play the build-up; startup work runs meanwhile. The destination is
    // mounted at the start of the 0.3 s hold so the whole launch fits 2.5 s.
    await _controller
        .animateTo(SplashTimeline.fraction(SplashTimeline.hold))
        .orCancel
        .catchError((_) {});
    final page = await ready; // Holds on the full logo only if still loading.
    if (!mounted) return;
    setState(() => _destination = page);
    // Let the destination lay out its first frame before the cross-fade.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _controller.animateTo(1).orCancel.catchError((_) {});
    if (mounted) setState(() => _splashVisible = false);
  }

  /// Resolves where the app should open, warming data on the way.
  Future<Widget> _prepareDestination() async {
    try {
      await widget.startup;
    } catch (_) {
      // Firebase could not start: continue signed-out rather than crash on
      // the launch screen. Sign-in will report the problem.
    }
    if (!mounted) return const SizedBox.shrink();

    final signedIn = await _restoreSession();
    if (!mounted) return const SizedBox.shrink();
    final app = context.read<AppController>();
    if (signedIn) {
      // Start loading the feed now instead of after the splash.
      app.startFirestoreCatalogStream();
    }
    return switch (resolveSplashDestination(
      onboardingDone: app.onboardingDone,
      signedIn: signedIn,
    )) {
      SplashDestination.onboarding => const OnboardingScreen(),
      SplashDestination.login => const LoginScreen(),
      SplashDestination.marketplace => const MarketplaceShell(),
    };
  }

  Future<bool> _restoreSession() async {
    try {
      final auth = FirebaseAuth.instance;
      if (auth.currentUser != null) return true;
      // The persisted session may still be loading; wait briefly.
      final user = await auth.authStateChanges().first.timeout(
        const Duration(milliseconds: 1500),
      );
      return user != null;
    } catch (_) {
      return false; // Firebase not initialised (tests) or timed out.
    }
  }

  @override
  Widget build(BuildContext context) {
    final splash = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.white,
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final fade = Curves.easeOut.transform(
            ((_controller.value -
                        SplashTimeline.fraction(SplashTimeline.exit)) /
                    (1 - SplashTimeline.fraction(SplashTimeline.exit)))
                .clamp(0.0, 1.0),
          );
          return Opacity(
            opacity: 1 - fade,
            child: ColoredBox(
              // The brand background is always white, also in dark mode,
              // matching the native Android launch window.
              color: Colors.white,
              child: Center(
                child: Semantics(
                  image: true,
                  label: '9ach! student marketplace',
                  child: NineachBrandMark(progress: _controller.value),
                ),
              ),
            ),
          );
        },
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (_destination != null)
          ExcludeSemantics(excluding: _splashVisible, child: _destination!),
        if (_splashVisible) AbsorbPointer(child: splash),
      ],
    );
  }
}

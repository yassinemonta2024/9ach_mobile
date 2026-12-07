import 'package:flutter/material.dart';

/// Pushes [page] with the app's standard transition.
///
/// Chapitre 4 §2.1: this is exactly
/// `Navigator.push(context, MaterialPageRoute(builder: (_) => page))`,
/// written once so every screen can call `go(context, Page())`.
/// `Navigator.pop(context)` goes back, as in the course.
Future<T?> go<T>(BuildContext context, Widget page) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

/// Replaces the current route with [page] (e.g. after login).
Future<T?> goReplace<T>(BuildContext context, Widget page) =>
    Navigator.pushReplacement<T, void>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );

/// Incoming pages fade in while sliding a short distance from the right;
/// the page underneath drifts left and dims slightly. Registered in the theme
/// so every [MaterialPageRoute] uses it.
class SoftSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftSlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final incoming = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outgoing = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );

    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-.08, 0),
      ).animate(outgoing),
      child: FadeTransition(
        opacity: Tween(begin: 1.0, end: .85).animate(outgoing),
        child: SlideTransition(
          position: Tween(
            begin: const Offset(.12, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: FadeTransition(opacity: incoming, child: child),
        ),
      ),
    );
  }
}

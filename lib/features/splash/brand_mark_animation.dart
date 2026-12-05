import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Timeline of the launch animation, in seconds. Everything is derived from
/// one controller value so the sequence can be scrubbed and tested.
abstract class SplashTimeline {
  static const total = 2.5;

  /// Point at which the full logo is on screen and the app may be mounted
  /// underneath (start of the hold).
  static const hold = 2.2;

  /// Start of the cross-fade into the application.
  static const exit = 2.3;

  static double fraction(double seconds) => seconds / total;
}

/// The original logo bitmap, split into pixel-exact transparent layers by
/// `tools/splash/split_logo.py`. Rects are in source pixels inside the
/// 918×354 logo canvas, so the assembled mark is identical to the original.
abstract class _Layers {
  static const canvas = Size(918, 354);
  static const pin = _Layer('pin', Rect.fromLTWH(0, 0, 228, 312));
  static const a = _Layer('a', Rect.fromLTWH(240, 82, 226, 187));
  static const c = _Layer('c', Rect.fromLTWH(454, 82, 170, 187));
  static const h = _Layer('h', Rect.fromLTWH(637, 26, 166, 240));
  static const exclamation = _Layer('excl', Rect.fromLTWH(830, 17, 88, 337));
  static const tagline = _Layer('tagline', Rect.fromLTWH(119, 286, 676, 68));
  static const all = [pin, a, c, h, exclamation, tagline];
}

class _Layer {
  const _Layer(this.name, this.rect);
  final String name;
  final Rect rect;
  String get asset => 'assets/images/splash/logo_$name.png';
}

/// Decodes every layer ahead of the first animated frame.
Future<void> precacheBrandMark(BuildContext context) => Future.wait([
  for (final layer in _Layers.all)
    precacheImage(AssetImage(layer.asset), context),
]);

/// The animated 9ach! mark. [progress] runs 0→1 over [SplashTimeline.total].
///
/// Sequence:
/// * 0.0–0.4 s  clean white canvas.
/// * 0.4–0.9 s  the pin-shaped "9" grows from the centre of the screen with a
///   light spring.
/// * 0.9–1.5 s  the pin glides to its place while "a", "c", "h" slide out
///   from behind it, staggered.
/// * 1.5–1.8 s  the "!" drops in, lands with a small squash and one rebound.
/// * 1.8–2.2 s  the tagline fades up.
/// * 2.2–2.5 s  hold, then the mark lifts slightly as the app fades in.
class NineachBrandMark extends StatelessWidget {
  const NineachBrandMark({super.key, required this.progress});

  final double progress;

  double get _seconds => progress * SplashTimeline.total;

  /// 0→1 between [start] and [end] seconds, shaped by [curve].
  double _phase(double start, double end, [Curve curve = Curves.linear]) =>
      curve.transform(((_seconds - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 64).clamp(240.0, 380.0);
    final unit = width / _Layers.canvas.width;

    // The "9" first appears alone at the exact centre of the logo box, which
    // is the centre of the screen, then travels to its place.
    final pinRect = _Layers.pin.rect;
    final centreShift = Offset(
      _Layers.canvas.width / 2 - pinRect.center.dx,
      _Layers.canvas.height / 2 - pinRect.center.dy,
    );
    final grow = _phase(.4, .9, const _Spring());
    final glide = _phase(.9, 1.3, Curves.easeInOutCubic);

    final layers = <Widget>[
      // Letters are painted first so they emerge from behind the pin.
      for (final (layer, start) in [
        (_Layers.a, 1.0),
        (_Layers.c, 1.07),
        (_Layers.h, 1.14),
      ])
        _letter(layer, start, unit),
      _place(
        _Layers.pin,
        unit,
        offset: centreShift * (1 - glide),
        scale: grow,
        opacity: _phase(.4, .55),
      ),
      _exclamation(unit),
      _place(
        _Layers.tagline,
        unit,
        offset: Offset(0, 14 * (1 - _phase(1.8, 2.2, Curves.easeOutCubic))),
        opacity: _phase(1.8, 2.15, Curves.easeOut),
      ),
    ];

    // Gentle lift during the exit cross-fade.
    final lift = 1 + .035 * _phase(SplashTimeline.exit, 2.5, Curves.easeIn);

    return Transform.scale(
      scale: lift,
      child: SizedBox(
        width: width,
        height: _Layers.canvas.height * unit,
        child: Stack(clipBehavior: Clip.none, children: layers),
      ),
    );
  }

  Widget _letter(_Layer layer, double start, double unit) {
    final t = _phase(start, start + .36, Curves.easeOutCubic);
    return _place(
      layer,
      unit,
      offset: Offset(-64 * (1 - t), 0),
      opacity: _phase(start, start + .22),
    );
  }

  Widget _exclamation(double unit) {
    // 0–60 %: accelerating fall from above; 60–100 %: one small rebound.
    final p = _phase(1.5, 1.8);
    double dy;
    double squash = 1;
    if (p < .6) {
      dy = -150 * (1 - Curves.easeIn.transform(p / .6));
    } else {
      final q = (p - .6) / .4;
      dy = -9 * math.sin(math.pi * q) * (1 - q * .3);
      if (q < .35) squash = 1 - .06 * math.sin(math.pi * q / .35);
    }
    return _place(
      _Layers.exclamation,
      unit,
      offset: Offset(0, p == 0 ? -150 : dy),
      opacity: _phase(1.5, 1.6),
      scaleY: squash,
    );
  }

  Widget _place(
    _Layer layer,
    double unit, {
    Offset offset = Offset.zero,
    double scale = 1,
    double scaleY = 1,
    double opacity = 1,
  }) {
    final rect = layer.rect;
    return Positioned(
      left: (rect.left + offset.dx) * unit,
      top: (rect.top + offset.dy) * unit,
      width: rect.width * unit,
      height: rect.height * unit,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: scaleY == 1 ? Alignment.center : Alignment.bottomCenter,
          transform: Matrix4.diagonal3Values(scale, scale * scaleY, 1),
          child: Image.asset(
            layer.asset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Underdamped spring: overshoots about 5 % once, then settles exactly at 1.
class _Spring extends Curve {
  const _Spring();

  @override
  double transformInternal(double t) =>
      1 - math.exp(-4.5 * t) * math.cos(1.6 * math.pi * t) * (1 - t);
}

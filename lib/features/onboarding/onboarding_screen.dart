import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/state/app_controller.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final movement = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
    Animation<double> fade(double start) => reduceMotion
        ? const AlwaysStoppedAnimation(1)
        : CurvedAnimation(
            parent: _entrance,
            curve: Interval(start, 1, curve: Curves.easeOutCubic),
          );

    final photo = FadeTransition(
      opacity: fade(0),
      child: ScaleTransition(
        scale: reduceMotion
            ? const AlwaysStoppedAnimation(1)
            : Tween<double>(begin: .96, end: 1).animate(movement),
        child: const _HeroPhoto(),
      ),
    );
    final copy = FadeTransition(
      opacity: fade(.2),
      child: SlideTransition(
        position: reduceMotion
            ? const AlwaysStoppedAnimation(Offset.zero)
            : Tween<Offset>(
                begin: const Offset(0, .12),
                end: Offset.zero,
              ).animate(movement),
        child: const _Copy(),
      ),
    );
    final start = FilledButton(
      onPressed: () => _continue(context),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: .4,
        ),
      ),
      child: const Text('COMMENCER'),
    );

    return Scaffold(
      backgroundColor: AppColors.accent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final skip = Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _continue(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(48, 48),
                      ),
                      child: const Text('Passer'),
                    ),
                  );

                  // Wide windows (tablet, web, desktop): text beside photo.
                  if (constraints.maxWidth >= 720) {
                    return Column(
                      children: [
                        skip,
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    copy,
                                    const SizedBox(height: 32),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 360,
                                      ),
                                      child: start,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 48),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 4 / 5,
                                    child: photo,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  // Phones: photo on top, copy and action below. Very short
                  // screens drop the photo rather than squeezing the text.
                  final showPhoto = constraints.maxHeight >= 560;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      skip,
                      if (showPhoto) ...[
                        Expanded(child: photo),
                        const SizedBox(height: 28),
                      ] else
                        const Spacer(),
                      copy,
                      const SizedBox(height: 28),
                      start,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _continue(BuildContext context) {
    context.read<AppController>().finishOnboarding();
    goReplace(context, const LoginScreen());
  }
}

class _Copy extends StatelessWidget {
  const _Copy();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'TROUVE LES\nMEILLEURES\nAFFAIRES PRÈS\nDE TOI',
        style: TextStyle(
          color: Colors.white,
          fontSize: 36,
          height: 1,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
        ),
      ),
      SizedBox(height: 14),
      SizedBox(
        width: 300,
        child: Text(
          'Une marketplace campus simple, rapide et pensée pour les étudiants.',
          style: TextStyle(
            color: Color(0xE6FFFFFF),
            fontSize: 15,
            height: 1.45,
          ),
        ),
      ),
    ],
  );
}

/// The campus-desk photo, shown in full colour in a rounded card.
class _HeroPhoto extends StatelessWidget {
  const _HeroPhoto();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      // Thin light rim so the photo separates cleanly from the green.
      border: Border.all(color: Colors.white.withValues(alpha: .22), width: 1),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33043D2B),
          blurRadius: 32,
          offset: Offset(0, 14),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(27),
      child: Image.asset(
        'assets/images/laptop_bundle.png',
        fit: BoxFit.cover,
        // Keep the backpack and laptop in frame when the card is cropped.
        alignment: const Alignment(0, .15),
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Bureau d’étudiant avec un sac, un ordinateur portable et un casque',
      ),
    ),
  );
}

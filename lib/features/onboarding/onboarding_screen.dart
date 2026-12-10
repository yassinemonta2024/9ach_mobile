import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/state/app_controller.dart';

/// Welcome page shown after the splash when nobody is logged in.
///
/// It has 4 pieces: a photo, a title + text, a « COMMENCER » button and a
/// « Passer » button. Both buttons do the same thing: go to the login page.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  /// Called by both buttons.
  void _continue(BuildContext context) {
    // 1. Remember in the shared AppController that the welcome was seen.
    context.read<AppController>().finishOnboarding();
    // 2. Replace this page with the login page (no "back" to here).
    goReplace(context, const LoginScreen());
  }

  @override
  Widget build(BuildContext context) {
    // ---- The 4 pieces of the page ----
    final skipButton = Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => _continue(context),
        style: TextButton.styleFrom(foregroundColor: Colors.white),
        child: const Text('Passer'),
      ),
    );

    // FadeSlideIn = appears with a short fade + slide (shared widget).
    const photo = FadeSlideIn(child: _Photo());
    const texts = FadeSlideIn(
      delay: Duration(milliseconds: 150),
      child: _Texts(),
    );

    final startButton = FilledButton(
      onPressed: () => _continue(context),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
      child: const Text('COMMENCER'),
    );

    // ---- The layout ----
    return Scaffold(
      backgroundColor: AppColors.accent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          // LayoutBuilder tells us the available width and height.
          child: LayoutBuilder(
            builder: (context, size) {
              // Wide screen (tablet, web, PC): texts on the left, photo on
              // the right.
              if (size.maxWidth >= 720) {
                return Column(
                  children: [
                    skipButton,
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                texts,
                                const SizedBox(height: 32),
                                SizedBox(width: 360, child: startButton),
                              ],
                            ),
                          ),
                          const SizedBox(width: 48),
                          const Expanded(child: photo),
                        ],
                      ),
                    ),
                  ],
                );
              }

              // Phone: photo on top, then texts and button. On a very
              // short screen there is no room for the photo, so we hide it.
              final hasRoomForPhoto = size.maxHeight >= 560;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  skipButton,
                  if (hasRoomForPhoto)
                    const Expanded(child: photo)
                  else
                    const Spacer(),
                  const SizedBox(height: 28),
                  texts,
                  const SizedBox(height: 28),
                  startButton,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Big title + one sentence, in white.
class _Texts extends StatelessWidget {
  const _Texts();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TROUVE LES\nMEILLEURES\nAFFAIRES PRÈS\nDE TOI',
          style: TextStyle(
            color: Colors.white,
            fontSize: 36,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 14),
        SizedBox(
          width: 300,
          child: Text(
            'Une marketplace campus simple, rapide et pensée pour les étudiants.',
            style: TextStyle(color: Colors.white, fontSize: 15, height: 1.45),
          ),
        ),
      ],
    );
  }
}

/// The photo in a card with rounded corners, a thin white border and a soft
/// shadow, so it stands out from the green background.
class _Photo extends StatelessWidget {
  const _Photo();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: .22)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33043D2B), // dark green, 20% opacity
            blurRadius: 32,
            offset: Offset(0, 14), // shadow slightly below the photo
          ),
        ],
      ),
      child: ClipRRect(
        // 27 (not 28) so the image fits just inside the 1px border.
        borderRadius: BorderRadius.circular(27),
        child: Image.asset(
          'assets/images/laptop_bundle.png',
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          semanticLabel: 'Bureau d’étudiant avec un sac, un ordinateur portable et un casque',
        ),
      ),
    );
  }
}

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
    return Scaffold(
      backgroundColor: AppColors.accent,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              right: -84,
              bottom: 74,
              child: ScaleTransition(
                scale: reduceMotion
                    ? const AlwaysStoppedAnimation(1)
                    : Tween<double>(begin: .82, end: 1).animate(movement),
                child: Opacity(
                  opacity: .28,
                  child: Image.asset(
                    'assets/images/laptop_bundle.png',
                    width: 380,
                    height: 380,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            FadeTransition(
              opacity: reduceMotion
                  ? const AlwaysStoppedAnimation(1)
                  : movement,
              child: SlideTransition(
                position: reduceMotion
                    ? const AlwaysStoppedAnimation(Offset.zero)
                    : Tween<Offset>(
                        begin: const Offset(0, .08),
                        end: Offset.zero,
                      ).animate(movement),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _continue(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Passer'),
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'TROUVE LES\nMEILLEURES\nAFFAIRES PRES\nDE TOI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          height: .98,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const SizedBox(
                        width: 270,
                        child: Text(
                          'Une marketplace campus simple, rapide et pensee pour les etudiants.',
                          style: TextStyle(color: Colors.white, height: 1.45),
                        ),
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () => _continue(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.ink,
                          minimumSize: const Size.fromHeight(56),
                        ),
                        child: const Text('COMMENCER'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _continue(BuildContext context) {
    context.read<AppController>().finishOnboarding();
    goReplace(context, const LoginScreen());
  }
}

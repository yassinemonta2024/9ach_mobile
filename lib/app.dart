import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/onboarding/onboarding_screen.dart';
import 'package:nineach/state/app_controller.dart';

class NineachApp extends StatelessWidget {
  const NineachApp({super.key});
  @override
  Widget build(BuildContext context) => Consumer<AppController>(
    builder: (_, app, _) => MaterialApp(
      title: '9ach!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      home: app.onboardingDone ? const LoginScreen() : const OnboardingScreen(),
    ),
  );
}

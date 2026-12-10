import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/splash/splash_screen.dart';

class NineachApp extends StatelessWidget {
  const NineachApp({super.key, this.startup});

  /// Startup work the launch splash waits for (Firebase initialisation).
  final Future<void>? startup;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '9ach!',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: SplashScreen(startup: startup),
  );
}

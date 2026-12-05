import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/splash/splash_screen.dart';
import 'package:nineach/state/app_controller.dart';

class NineachApp extends StatelessWidget {
  const NineachApp({super.key, this.startup});

  /// Startup work the launch splash waits for (Firebase initialisation).
  final Future<void>? startup;

  @override
  Widget build(BuildContext context) => Consumer<AppController>(
    builder: (_, app, _) => MaterialApp(
      title: '9ach!',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      home: SplashScreen(startup: startup),
    ),
  );
}

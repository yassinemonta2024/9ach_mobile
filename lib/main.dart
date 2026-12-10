import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'package:nineach/app.dart';
import 'package:nineach/firebase_options.dart';
import 'package:nineach/state/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase starts in parallel with the launch animation instead of
  // blocking the first frame; the splash waits for it before opening any
  // Firebase-backed screen.
  final firebaseReady = Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => AppController(),
      child: NineachApp(startup: firebaseReady),
    ),
  );
}

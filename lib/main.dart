import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'state/app_controller.dart';

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => AppController(),
    child: const NineachApp(),
  ),
);

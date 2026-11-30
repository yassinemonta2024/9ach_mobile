import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/state/app_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          SwitchListTile(
            value: app.themeMode == ThemeMode.dark,
            onChanged: app.toggleTheme,
            title: const Text('Mode sombre'),
          ),
          SwitchListTile(
            value: true,
            onChanged: (_) {},
            title: const Text('Notifications'),
          ),
          ListTile(
            title: const Text('Supprimer mon compte'),
            leading: const Icon(Icons.delete_outline),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/features/auth/login_screen.dart';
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
          const Divider(),
          ListTile(
            title: const Text('Se déconnecter'),
            leading: const Icon(Icons.logout_rounded),
            onTap: () async {
              await FirebaseAuthRepository().signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

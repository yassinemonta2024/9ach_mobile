import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/data/auth.dart';
import 'package:nineach/features/auth/login_screen.dart';
import 'package:nineach/features/profile/edit_profile_screen.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/state/app_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Modifier mon profil'),
            leading: const Icon(Icons.person_outline_rounded),
            onTap: () => go(context, const EditProfileScreen()),
          ),
          const Divider(),
          ListTile(
            title: const Text('Se déconnecter'),
            leading: const Icon(Icons.logout_rounded),
            onTap: () async {
              app.stopFirestoreStreams();
              await signOut();
              if (context.mounted) _goToLogin(context);
            },
          ),
          ListTile(
            title: const Text(
              'Supprimer mon compte',
              style: TextStyle(color: Color(0xFFB42318)),
            ),
            leading: const Icon(Icons.delete_outline, color: Color(0xFFB42318)),
            onTap: () => _confirmDelete(context),
          ),
        ],
      ),
    );
  }

  void _goToLogin(BuildContext context) => Navigator.of(context)
      .pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );

  /// Chapitre 4: `showDialog` returns the value given to `Navigator.pop`.
  Future<void> _confirmDelete(BuildContext context) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (password == null || !context.mounted) return;
    final app = context.read<AppController>();
    try {
      await deleteAccount(password);
      app.stopFirestoreStreams();
      if (context.mounted) _goToLogin(context);
    } on AuthException catch (error) {
      if (!context.mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    }
  }
}

/// Asks for the password; closes with it (or with null on "Annuler").
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Supprimer mon compte ?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Tes annonces et ton profil seront supprimés définitivement. '
          'Entre ton mot de passe pour confirmer.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Mot de passe'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB42318)),
        onPressed: () {
          if (_password.text.isNotEmpty) Navigator.pop(context, _password.text);
        },
        child: const Text('Supprimer'),
      ),
    ],
  );
}

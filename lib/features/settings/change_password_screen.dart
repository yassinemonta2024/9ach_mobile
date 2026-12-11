import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// « Changer le mot de passe » (Chapitre 3: Form + validators).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.change});

  /// Replaced in tests; the app uses [changePassword] (Firebase).
  final Future<void> Function({
    required String currentPassword,
    required String newPassword,
  })?
  change;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await (widget.change ?? changePassword)(
        currentPassword: _current.text,
        newPassword: _next.text,
      );
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Mot de passe modifié.',
        tone: ActionFeedbackTone.success,
      );
      Navigator.pop(context);
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Changer le mot de passe')),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          PasswordField(
            label: 'Mot de passe actuel',
            controller: _current,
            validator: AuthValidators.password,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          PasswordField(
            label: 'Nouveau mot de passe',
            controller: _next,
            newPassword: true,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final error = AuthValidators.newPassword(value);
              if (error != null) return error;
              return value == _current.text
                  ? 'Choisis un mot de passe différent de l’actuel'
                  : null;
            },
          ),
          const SizedBox(height: 16),
          PasswordField(
            label: 'Confirmer le nouveau mot de passe',
            controller: _confirm,
            newPassword: true,
            onSubmitted: (_) => _save(),
            validator: (value) => value != _next.text
                ? 'Les deux mots de passe ne correspondent pas'
                : null,
          ),
          const SizedBox(height: 24),
          AuthPrimaryButton(
            label: _saving ? 'Enregistrement…' : 'Enregistrer',
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    ),
  );
}

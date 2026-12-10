import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

/// Asks for an e-mail, sends the Firebase reset link, then shows a
/// confirmation.
class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key, this.sendReset});

  /// Replaced in tests; the app uses [sendPasswordReset] (Firebase).
  final Future<void> Function(String email)? sendReset;

  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      await (widget.sendReset ?? sendPasswordReset)(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    children: [
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .04),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: _sent ? _sentState(context) : _formState(),
      ),
    ],
  );

  Widget _formState() => Column(
    key: const ValueKey('form'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AuthHeader(
        icon: Icons.lock_reset_rounded,
        title: 'Mot de passe oublié ?',
        subtitle:
            'Entre ton adresse e-mail, on t’envoie un lien pour en '
            'choisir un nouveau.',
      ),
      Form(
        key: _form,
        child: AuthField(
          label: 'Adresse e-mail',
          hint: 'exemple@email.com',
          icon: Icons.mail_outline_rounded,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          validator: AuthValidators.email,
          onSubmitted: (_) => _submit(),
        ),
      ),
      const SizedBox(height: 8),
      AuthPrimaryButton(
        label: _sending ? 'Envoi…' : 'Envoyer le lien',
        onPressed: _sending ? null : _submit,
      ),
    ],
  );

  Widget _sentState(BuildContext context) => Column(
    key: const ValueKey('sent'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AuthHeader(
        icon: Icons.mark_email_read_outlined,
        title: 'Vérifie ta boîte mail',
        subtitle:
            'Si un compte existe pour ${_email.text.trim()}, tu vas recevoir '
            'un lien de réinitialisation.',
      ),
      AuthPrimaryButton(
        label: 'Retour à la connexion',
        onPressed: () => Navigator.maybePop(context),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => setState(() => _sent = false),
        child: const Text('Changer d’adresse e-mail'),
      ),
    ],
  );
}

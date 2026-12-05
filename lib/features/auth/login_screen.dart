import 'package:flutter/material.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/register_screen.dart';
import 'package:nineach/features/auth/reset_password_screen.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.authRepository});

  final AuthRepository? authRepository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await (widget.authRepository ?? FirebaseAuthRepository()).signIn(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      goReplace(context, const MarketplaceShell());
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    showBack: false,
    footer: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Pas encore de compte ?',
          style: TextStyle(color: AppColors.muted),
        ),
        TextButton(
          onPressed: () => go(context, const RegisterScreen()),
          child: const Text(
            'Créer un compte',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
    children: [
      const BrandMark(),
      const SizedBox(height: 48),
      const AuthHeader(
        title: 'Bon retour 👋',
        subtitle:
            'Connecte-toi pour retrouver les bonnes affaires de ton campus.',
      ),
      Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Adresse e-mail',
                hint: 'exemple@email.com',
                icon: Icons.mail_outline_rounded,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: AuthValidators.email,
              ),
              PasswordField(
                controller: _password,
                onSubmitted: (_) => _submit(),
                validator: AuthValidators.password,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => go(context, const ResetScreen()),
                  child: const Text(
                    'Mot de passe oublié ?',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AuthPrimaryButton(
                label: _submitting ? 'Connexion en cours…' : 'Se connecter',
                onPressed: _submitting ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

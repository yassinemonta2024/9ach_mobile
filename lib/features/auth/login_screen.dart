import 'package:flutter/material.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/register_screen.dart';
import 'package:nineach/features/auth/reset_password_screen.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    // Demo mode: no credentials required, go straight in.
    FocusScope.of(context).unfocus();
    goReplace(context, const MarketplaceShell());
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
                label: 'E-mail universitaire',
                hint: 'prenom.nom@universite.tn',
                icon: Icons.mail_outline_rounded,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              PasswordField(
                controller: _password,
                onSubmitted: (_) => _submit(),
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
              AuthPrimaryButton(label: 'Se connecter', onPressed: _submit),
            ],
          ),
        ),
      ),
    ],
  );
}

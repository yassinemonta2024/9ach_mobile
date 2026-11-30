import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  bool _acceptedTerms = false;
  bool _showTermsError = false;

  void _submit() {
    final valid = _form.currentState?.validate() ?? false;
    setState(() => _showTermsError = !_acceptedTerms);
    if (!valid || !_acceptedTerms) return;
    FocusScope.of(context).unfocus();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MarketplaceShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    footer: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Déjà inscrit·e ?',
          style: TextStyle(color: AppColors.muted),
        ),
        TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: const Text(
            'Se connecter',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
    children: [
      const AuthHeader(
        icon: Icons.school_outlined,
        title: 'Rejoins ton campus',
        subtitle: 'Crée ton compte avec ton e-mail universitaire.',
      ),
      Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthField(
                label: 'Nom complet',
                hint: 'Yassine Saidi',
                icon: Icons.person_outline_rounded,
                autofillHints: [AutofillHints.name],
                validator: AuthValidators.required,
              ),
              const AuthField(
                label: 'E-mail universitaire',
                hint: 'prenom.nom@universite.tn',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: [AutofillHints.email],
                validator: AuthValidators.email,
              ),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AuthField(
                      label: 'Établissement',
                      hint: 'FST, INSAT…',
                      icon: Icons.apartment_rounded,
                      validator: AuthValidators.required,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: AuthField(
                      label: 'Filière',
                      hint: 'Informatique',
                      icon: Icons.menu_book_outlined,
                      validator: AuthValidators.required,
                    ),
                  ),
                ],
              ),
              const PasswordField(
                newPassword: true,
                validator: AuthValidators.newPassword,
              ),
              _TermsCheckbox(
                value: _acceptedTerms,
                showError: _showTermsError,
                onChanged: (value) => setState(() {
                  _acceptedTerms = value;
                  if (value) _showTermsError = false;
                }),
              ),
              const SizedBox(height: 16),
              AuthPrimaryButton(label: 'Créer mon compte', onPressed: _submit),
            ],
          ),
        ),
      ),
    ],
  );
}

class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox({
    required this.value,
    required this.showError,
    required this.onChanged,
  });
  final bool value;
  final bool showError;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(10),
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? AppColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: value
                    ? AppColors.accent
                    : showError
                    ? const Color(0xFFE5484D)
                    : AppColors.muted,
                width: 1.6,
              ),
            ),
            child: value
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'J’accepte les règles de la communauté 9ach!',
              style: TextStyle(
                fontSize: 13,
                color: showError ? const Color(0xFFE5484D) : AppColors.body,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

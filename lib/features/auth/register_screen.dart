import 'package:flutter/material.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/features/auth/widgets/auth_widgets.dart';
import 'package:nineach/features/shell/marketplace_shell.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _school = TextEditingController();
  final _field = TextEditingController();
  final _password = TextEditingController();
  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _school.dispose();
    _field.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Chapitre 4 §3.3: open the list and wait for the name sent back by
  /// Navigator.pop(context, name) in [UniversityPickerScreen].
  Future<void> _chooseUniversity() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => UniversityPickerScreen(
          selected: _school.text.trim(),
          allowCustom: true,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _school.text = result);
  }

  Future<void> _submit() async {
    final valid = _form.currentState?.validate() ?? false;
    setState(() => _showTermsError = !_acceptedTerms);
    if (!valid || !_acceptedTerms || _submitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await register(
        email: _email.text,
        password: _password.text,
        profile: UserProfileInput(
          displayName: _name.text,
          school: _school.text,
          field: _field.text,
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MarketplaceShell()),
        (_) => false,
      );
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
        subtitle: 'Crée ton compte en quelques secondes.',
      ),
      Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Nom complet',
                hint: 'Yassine Saidi',
                icon: Icons.person_outline_rounded,
                autofillHints: [AutofillHints.name],
                validator: AuthValidators.required,
                controller: _name,
              ),
              AuthField(
                label: 'Adresse e-mail',
                hint: 'exemple@email.com',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: [AutofillHints.email],
                validator: AuthValidators.email,
                controller: _email,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AuthField(
                      label: 'Établissement',
                      hint: 'FST, INSAT…',
                      icon: Icons.apartment_rounded,
                      validator: AuthValidators.required,
                      controller: _school,
                      suffix: IconButton(
                        tooltip: 'Choisir dans la liste',
                        icon: const Icon(Icons.list_alt_rounded),
                        onPressed: _chooseUniversity,
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: AuthField(
                      label: 'Filière',
                      hint: 'Informatique',
                      icon: Icons.menu_book_outlined,
                      validator: AuthValidators.required,
                      controller: _field,
                    ),
                  ),
                ],
              ),
              PasswordField(
                newPassword: true,
                validator: AuthValidators.newPassword,
                controller: _password,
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
              AuthPrimaryButton(
                label: _submitting ? 'Création en cours…' : 'Créer mon compte',
                onPressed: _submitting ? null : _submit,
              ),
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

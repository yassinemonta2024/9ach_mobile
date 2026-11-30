import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';

/// "9ach!" wordmark with the accent-coloured exclamation mark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 26});
  final double size;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: const [
        TextSpan(text: '9ach'),
        TextSpan(
          text: '!',
          style: TextStyle(color: AppColors.accent),
        ),
      ],
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
        color: AppColors.ink,
      ),
    ),
    semanticsLabel: '9ach!',
  );
}

/// White page with an optional back button, scrollable content that stays
/// clear of the keyboard, and staggered entrance of [children].
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.children,
    this.showBack = true,
    this.footer,
  });

  final List<Widget> children;
  final bool showBack;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    body: SafeArea(
      child: Column(
        children: [
          if (showBack)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SquareIconButton(
                  tooltip: 'Retour',
                  icon: Icons.chevron_left_rounded,
                  background: Colors.white,
                  border: true,
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              children: [
                for (var i = 0; i < children.length; i++)
                  FadeSlideIn(
                    delay: Duration(milliseconds: 45 * (i < 8 ? i : 8)),
                    child: children[i],
                  ),
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: footer,
            ),
        ],
      ),
    ),
  );
}

/// Icon tile + title + subtitle at the top of an auth page.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
  });

  final String title;
  final String subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (icon != null) ...[
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: AppColors.accent, size: 28),
        ),
        const SizedBox(height: 20),
      ],
      Text(
        title,
        style: const TextStyle(
          fontSize: 26,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: const TextStyle(color: AppColors.muted, height: 1.45),
      ),
      const SizedBox(height: 28),
    ],
  );
}

/// Label above a filled text field.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.controller,
    this.validator,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.obscureText = false,
    this.suffix,
    this.onSubmitted,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          obscureText: obscureText,
          onFieldSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: suffix,
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE5484D)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFFE5484D),
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Password [AuthField] with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    this.label = 'Mot de passe',
    this.controller,
    this.validator,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.newPassword = false,
  });

  final String label;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool newPassword;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AuthField(
    label: widget.label,
    hint: '••••••••',
    icon: Icons.lock_outline_rounded,
    controller: widget.controller,
    validator: widget.validator,
    obscureText: _hidden,
    textInputAction: widget.textInputAction,
    onSubmitted: widget.onSubmitted,
    autofillHints: [
      widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
    ],
    suffix: IconButton(
      tooltip: _hidden ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
      onPressed: () => setState(() => _hidden = !_hidden),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          key: ValueKey(_hidden),
          size: 20,
        ),
      ),
    ),
  );
}

/// Validators shared by the auth forms.
abstract class AuthValidators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Entre ton e-mail';
    if (!_email.hasMatch(v)) return 'E-mail invalide';
    return null;
  }

  static String? password(String? value) =>
      (value ?? '').isEmpty ? 'Entre ton mot de passe' : null;

  static String? newPassword(String? value) =>
      (value ?? '').length < 6 ? '6 caractères minimum' : null;

  static String? required(String? value) =>
      (value?.trim() ?? '').isEmpty ? 'Champ requis' : null;
}

/// Full-width green call-to-action used across auth pages.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    child: Text(label),
  );
}

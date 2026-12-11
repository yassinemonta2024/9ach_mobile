import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/state/app_controller.dart';

/// Deliberate, understandable state for accounts suspended by a moderator.
class SuspendedAccountScreen extends StatefulWidget {
  const SuspendedAccountScreen({super.key});

  @override
  State<SuspendedAccountScreen> createState() => _SuspendedAccountScreenState();
}

class _SuspendedAccountScreenState extends State<SuspendedAccountScreen> {
  var _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      context.read<AppController>().stopFirestoreStreams();
      await signOut();
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
      setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.accentDark,
                  size: 31,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Compte temporairement suspendu',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              const Text(
                'Ton accès à la marketplace a été suspendu par l’administration. '
                'Tu peux contacter l’équipe 9ach pour demander une révision.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.45),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: _signingOut ? null : _signOut,
                icon: _signingOut
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

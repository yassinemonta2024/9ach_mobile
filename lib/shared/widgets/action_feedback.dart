import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

/// A short, accessible confirmation for an action that changed (or could not
/// change) marketplace data.  Keeping this in one place makes the feedback
/// consistent across sign-in, offers and listings.
enum ActionFeedbackTone { success, error, info }

void showActionFeedback(
  BuildContext context, {
  required String message,
  required ActionFeedbackTone tone,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final (Color background, IconData icon, String label) = switch (tone) {
    ActionFeedbackTone.success => (
      AppColors.greenDark,
      Icons.check_circle_rounded,
      'Action réussie',
    ),
    ActionFeedbackTone.error => (
      const Color(0xFFB42318),
      Icons.error_rounded,
      'Action impossible',
    ),
    ActionFeedbackTone.info => (
      AppColors.ink,
      Icons.info_rounded,
      'Information',
    ),
  };

  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: background,
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: AppColors.accentSoft,
                onPressed: onAction,
              ),
        content: Semantics(
          liveRegion: true,
          label: label,
          child: Row(
            children: [
              Icon(icon, color: Colors.white, semanticLabel: label),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
}

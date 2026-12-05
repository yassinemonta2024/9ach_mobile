import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';

/// The floating chat composer shared by local previews and Firebase chat.
class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    this.quickReplies = const [],
    this.onAttachment,
    this.onCamera,
    this.isSending = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSend;
  final List<String> quickReplies;
  final VoidCallback? onAttachment;
  final VoidCallback? onCamera;
  final bool isSending;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final canSend = value.text.trim().isNotEmpty && !isSending;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: canSend || quickReplies.isEmpty
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                        itemCount: quickReplies.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, index) => ActionChip(
                          label: Text(quickReplies[index]),
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accentDark,
                          ),
                          backgroundColor: AppColors.accentSoft,
                          visualDensity: VisualDensity.compact,
                          onPressed: isSending
                              ? null
                              : () => onSend(quickReplies[index]),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                elevation: 3,
                shadowColor: AppColors.ink.withValues(alpha: .10),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (onAttachment != null)
                        _ComposerIconButton(
                          tooltip: 'Ajouter une pièce jointe',
                          icon: Icons.attach_file_rounded,
                          filled: true,
                          onPressed: isSending ? null : onAttachment,
                        ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          minLines: 1,
                          maxLines: 5,
                          maxLength: 2000,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.newline,
                          onSubmitted: (_) {
                            if (canSend) onSend(controller.text);
                          },
                          decoration: InputDecoration(
                            hintText: 'Écrire un message…',
                            isDense: true,
                            counterText: value.text.length >= 1800
                                ? '${value.text.length}/2000'
                                : '',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            fillColor: Colors.transparent,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                      if (onCamera != null)
                        _ComposerIconButton(
                          tooltip: 'Prendre une photo',
                          icon: Icons.camera_alt_outlined,
                          onPressed: isSending ? null : onCamera,
                        ),
                      const SizedBox(width: 4),
                      _SendButton(
                        enabled: canSend,
                        sending: isSending,
                        onPressed: () => onSend(controller.text),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    color: AppColors.accentDark,
    style: IconButton.styleFrom(
      minimumSize: const Size.square(40),
      backgroundColor: filled ? AppColors.accentSoft : Colors.transparent,
      shape: const CircleBorder(),
    ),
  );
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.enabled,
    required this.sending,
    required this.onPressed,
  });

  final bool enabled;
  final bool sending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    label: 'Envoyer',
    child: AnimatedScale(
      scale: enabled ? 1 : .9,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: enabled ? AppColors.accent : const Color(0xFFC9D8D2),
          shape: BoxShape.circle,
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: .22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? onPressed : null,
            child: sending
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    Icons.send_rounded,
                    size: 20,
                    color: enabled ? Colors.white : AppColors.muted,
                  ),
          ),
        ),
      ),
    ),
  );
}

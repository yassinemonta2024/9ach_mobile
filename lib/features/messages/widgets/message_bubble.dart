import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/avatar.dart';

/// One chat bubble. Consecutive messages from the same sender form a group:
/// only the last bubble of a group gets the tail, avatar and timestamp.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.sender,
    required this.firstInGroup,
    required this.lastInGroup,
    this.seen = false,
  });

  final ChatMessage message;
  final bool mine;
  final UserProfile sender;
  final bool firstInGroup;
  final bool lastInGroup;

  /// For my messages: the other person opened the chat after it was sent.
  final bool seen;

  static const _avatarSize = 30.0;

  @override
  Widget build(BuildContext context) {
    const big = Radius.circular(20);
    const small = Radius.circular(6);
    final radius = mine
        ? BorderRadius.only(
            topLeft: big,
            bottomLeft: big,
            topRight: firstInGroup ? big : small,
            bottomRight: small,
          )
        : BorderRadius.only(
            topRight: big,
            bottomRight: big,
            topLeft: firstInGroup ? big : small,
            bottomLeft: small,
          );
    final maxWidth = MediaQuery.sizeOf(context).width * .72;

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: mine ? AppColors.accent : AppColors.surface,
          borderRadius: radius,
          boxShadow: mine
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            message.text,
            style: TextStyle(
              color: mine ? Colors.white : AppColors.ink,
              fontSize: 14.5,
              height: 1.35,
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: firstInGroup ? 10 : 3),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: mine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!mine) ...[
                if (lastInGroup)
                  Avatar(user: sender, size: _avatarSize)
                else
                  const SizedBox(width: _avatarSize),
                const SizedBox(width: 8),
              ],
              Flexible(child: bubble),
            ],
          ),
          if (lastInGroup)
            Padding(
              padding: EdgeInsets.only(
                top: 4,
                left: mine ? 0 : _avatarSize + 10,
                right: 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeLabel(message.sentAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 3),
                    Icon(
                      seen ? Icons.done_all_rounded : Icons.check_rounded,
                      size: 13,
                      color: seen ? AppColors.accent : AppColors.muted,
                      semanticLabel: seen ? 'Vu' : 'Envoyé',
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class DaySeparator extends StatelessWidget {
  const DaySeparator({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.body,
          ),
        ),
      ),
    ),
  );
}

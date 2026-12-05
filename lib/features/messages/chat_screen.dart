import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/messages/widgets/chat_composer.dart';
import 'package:nineach/features/messages/widgets/chat_listing_banner.dart';
import 'package:nineach/features/messages/firebase_chat_screen.dart';
import 'package:nineach/features/messages/widgets/message_bubble.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/shared/widgets/square_icon_button.dart';
import 'package:nineach/state/app_controller.dart';

/// One-to-one conversation about [item].
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.item});
  final Listing item;

  @override
  Widget build(BuildContext context) {
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        return FirebaseChatScreen(listing: item);
      }
    } catch (_) {
      // Firebase is intentionally absent from isolated widget tests.
    }
    return LegacyChatScreen(item: item);
  }
}

class LegacyChatScreen extends StatefulWidget {
  const LegacyChatScreen({super.key, required this.item});
  final Listing item;

  @override
  State<LegacyChatScreen> createState() => _LegacyChatScreenState();
}

class _LegacyChatScreenState extends State<LegacyChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final Conversation _conversation;

  /// Messages already on screen when the chat opened don't animate in.
  final Set<String> _initialIds = {};

  static const _quickReplies = [
    'Toujours disponible ?',
    'Le prix est négociable ?',
    'On se voit sur le campus ?',
  ];

  @override
  void initState() {
    super.initState();
    final app = context.read<AppController>();
    _conversation = app.conversationFor(widget.item);
    _initialIds.addAll(app.messagesIn(_conversation.id).map((m) => m.id));
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => app.markConversationRead(_conversation.id),
    );
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (context.read<AppController>().sendMessage(_conversation.id, text)) {
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final listing = app.listingById(widget.item.id) ?? widget.item;
    final person = _conversation.person;
    final messages = app.messagesIn(_conversation.id);
    final offers = app.offers.where((o) => o.listingId == listing.id).toList();
    final mine = listing.seller.id == app.currentUserId;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _ChatHeader(person: person),
      body: Column(
        children: [
          ChatListingBanner(
            listing: listing,
            offer: offers.isEmpty ? null : offers.last,
            mine: mine,
          ),
          Expanded(
            child: GestureDetector(
              onTap: _focus.unfocus,
              child: messages.isEmpty
                  ? _EmptyChat(person: person)
                  : _MessageList(
                      messages: messages,
                      person: person,
                      currentUserId: app.currentUserId,
                      animateExcept: _initialIds,
                    ),
            ),
          ),
          ChatComposer(
            controller: _input,
            focusNode: _focus,
            onSend: _send,
            quickReplies: mine ? const [] : _quickReplies,
          ),
        ],
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget implements PreferredSizeWidget {
  const _ChatHeader({required this.person});
  final UserProfile person;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    child: SafeArea(
      bottom: false,
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            SquareIconButton(
              tooltip: 'Retour',
              icon: Icons.chevron_left_rounded,
              background: Colors.white,
              border: true,
              onPressed: () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 12),
            Avatar(user: person, size: 40, online: true),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'En ligne',
                    style: TextStyle(fontSize: 12, color: AppColors.green),
                  ),
                ],
              ),
            ),
            SquareIconButton(
              tooltip: 'Voir le profil',
              icon: Icons.person_outline_rounded,
              foreground: AppColors.body,
              onPressed: () => go(context, ProfilePage(user: person)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Chat entries newest-first for a reversed list, so the view starts at the
/// bottom and stays pinned there as messages arrive.
class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.person,
    required this.currentUserId,
    required this.animateExcept,
  });

  final List<ChatMessage> messages;
  final UserProfile person;
  final String currentUserId;
  final Set<String> animateExcept;

  static const _groupGap = Duration(minutes: 5);

  bool _sameGroup(ChatMessage a, ChatMessage b) =>
      a.senderId == b.senderId &&
      isSameDay(a.sentAt, b.sentAt) &&
      b.sentAt.difference(a.sentAt).abs() < _groupGap;

  @override
  Widget build(BuildContext context) {
    final entries = <Widget>[];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final previous = i > 0 ? messages[i - 1] : null;
      final next = i < messages.length - 1 ? messages[i + 1] : null;
      if (previous == null || !isSameDay(previous.sentAt, m.sentAt)) {
        entries.add(
          DaySeparator(
            key: ValueKey(
              'day-${m.sentAt.year}-${m.sentAt.month}-${m.sentAt.day}',
            ),
            label: dayLabel(m.sentAt),
          ),
        );
      }
      final mine = m.senderId == currentUserId;
      final bubble = MessageBubble(
        message: m,
        mine: mine,
        sender: person,
        firstInGroup: previous == null || !_sameGroup(previous, m),
        lastInGroup: next == null || !_sameGroup(m, next),
      );
      entries.add(
        KeyedSubtree(
          key: ValueKey(m.id),
          child: animateExcept.contains(m.id)
              ? bubble
              : FadeSlideIn(
                  offset: Offset(mine ? 24 : -24, 8),
                  duration: const Duration(milliseconds: 280),
                  child: bubble,
                ),
        ),
      );
    }
    final reversed = entries.reversed.toList();

    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      itemCount: reversed.length,
      findChildIndexCallback: (key) {
        final index = reversed.indexWhere((w) => w.key == key);
        return index < 0 ? null : index;
      },
      itemBuilder: (_, index) => reversed[index],
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.person});
  final UserProfile person;

  @override
  Widget build(BuildContext context) => Center(
    child: FadeSlideIn(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Avatar(user: person, size: 72),
            const SizedBox(height: 16),
            Text(
              'Écris à ${person.name.split(' ').first}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pose une question ou propose un rendez-vous sur le campus.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
          ],
        ),
      ),
    ),
  );
}

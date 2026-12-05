import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/features/messages/data/firebase_chat_repository.dart';
import 'package:nineach/features/messages/firebase_chat_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/empty_state.dart';
import 'package:nineach/shared/widgets/fade_slide_in.dart';
import 'package:nineach/state/app_controller.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        return const _FirebaseMessagesScreen();
      }
    } catch (_) {
      // Firebase is intentionally absent from isolated widget tests.
    }
    return const _LegacyMessagesScreen();
  }
}

class _LegacyMessagesScreen extends StatelessWidget {
  const _LegacyMessagesScreen();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final chats = app.sortedConversations
        .where((c) => app.lastMessageIn(c.id) != null)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: chats.isEmpty
          ? const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Aucune conversation',
              message: 'Écris à un vendeur depuis une annonce pour commencer.',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
              itemCount: chats.length,
              itemBuilder: (_, index) => FadeSlideIn(
                delay: Duration(milliseconds: 50 * index),
                child: _ConversationTile(conversation: chats[index]),
              ),
            ),
    );
  }
}

class _FirebaseMessagesScreen extends StatelessWidget {
  const _FirebaseMessagesScreen();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: StreamBuilder<List<ChatThread>>(
        stream: FirebaseChatRepository().watchThreads(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Messages indisponibles',
              message: 'Vérifie ta connexion puis réessaie.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final threads = snapshot.data!;
          if (threads.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Aucune conversation',
              message: 'Écris à un vendeur depuis une annonce pour commencer.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
            itemCount: threads.length,
            itemBuilder: (_, index) => FadeSlideIn(
              delay: Duration(milliseconds: 50 * index),
              child: _FirebaseConversationTile(
                thread: threads[index],
                currentUserId: user.uid,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FirebaseConversationTile extends StatelessWidget {
  const _FirebaseConversationTile({
    required this.thread,
    required this.currentUserId,
  });

  final ChatThread thread;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    final fromMe = thread.lastMessageSenderId == currentUserId;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => go(
        context,
        FirebaseChatScreen(listing: _listingFromThread(thread), thread: thread),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          children: [
            Avatar(user: thread.otherUser, size: 50, online: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.otherUser.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        compactTimestamp(thread.lastMessageAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    thread.listingTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.accentDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    fromMe ? 'Toi : ${thread.lastMessage}' : thread.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.body),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Listing _listingFromThread(ChatThread thread) => Listing(
  id: thread.listingId,
  title: thread.listingTitle,
  price: thread.listingPrice,
  category: 'Autres',
  condition: ListingCondition.good,
  location: 'Campus',
  image: thread.listingImageUrl,
  seller: thread.otherUser,
  status: ListingStatus.active,
);

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation});
  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final last = app.lastMessageIn(conversation.id)!;
    final unread = app.unreadIn(conversation.id);
    final fromMe = last.senderId == app.currentUserId;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => go(context, ChatScreen(item: conversation.listing)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          children: [
            Avatar(user: conversation.person, size: 50, online: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.person.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        compactTimestamp(last.sentAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: unread > 0
                              ? AppColors.accent
                              : AppColors.muted,
                          fontWeight: unread > 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    conversation.listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.accentDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          fromMe ? 'Toi : ${last.text}' : last.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: unread > 0 ? AppColors.ink : AppColors.muted,
                            fontWeight: unread > 0
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

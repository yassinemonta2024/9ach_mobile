import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/messages/chat_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/empty_state.dart';
import 'package:nineach/state/app_controller.dart';

/// The list of my conversations. They are kept live by AppController
/// (one Firestore listener for the whole app, Chapitre 4 §7 – Provider).
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = _currentUser();
    final app = context.watch<AppController>();
    final threads = app.threads;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: user == null
          ? const EmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Connecte-toi',
              message: 'Connecte-toi pour voir tes conversations.',
            )
          : !app.threadsLoaded
          ? const Center(child: CircularProgressIndicator())
          : threads.isEmpty
          ? const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Aucune conversation',
              message: 'Écris à un vendeur depuis une annonce pour commencer.',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 120),
              itemCount: threads.length,
              itemBuilder: (_, index) =>
                  _ThreadTile(thread: threads[index], myId: user.uid),
            ),
    );
  }
}

/// FirebaseAuth is not started in widget tests: treat that as "logged out".
User? _currentUser() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.thread, required this.myId});

  final ChatThread thread;
  final String myId;

  @override
  Widget build(BuildContext context) {
    final fromMe = thread.lastMessageSenderId == myId;
    final unread = thread.isUnreadFor(myId);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      onTap: () => go(
        context,
        ChatScreen(listing: thread.listing, otherUser: thread.otherUser),
      ),
      leading: Avatar(user: thread.otherUser, size: 50),
      title: Text(
        thread.otherUser.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            thread.listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.accentDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            fromMe ? 'Toi : ${thread.lastMessage}' : thread.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: unread ? AppColors.ink : AppColors.body,
              fontWeight: unread ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            compactTimestamp(thread.lastMessageAt),
            style: TextStyle(
              fontSize: 12,
              color: unread ? AppColors.accent : AppColors.muted,
            ),
          ),
          if (unread) ...[
            const SizedBox(height: 6),
            const Icon(
              Icons.circle,
              size: 10,
              color: AppColors.accent,
              semanticLabel: 'Non lu',
            ),
          ],
        ],
      ),
    );
  }
}

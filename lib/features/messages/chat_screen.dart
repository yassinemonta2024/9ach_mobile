import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/data/auth.dart';
import 'package:nineach/data/chat.dart';
import 'package:nineach/data/listings.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/listings/listing_detail_screen.dart';
import 'package:nineach/features/offers/make_offer_sheet.dart';
import 'package:nineach/features/messages/widgets/chat_composer.dart';
import 'package:nineach/features/messages/widgets/message_bubble.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/features/reports/report_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/price_text.dart';

/// One-to-one conversation about [listing] with [otherUser]
/// (the seller by default, when a buyer opens it from a listing).
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.listing, this.otherUser});

  final Listing listing;
  final UserProfile? otherUser;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final UserProfile _otherUser = widget.otherUser ?? widget.listing.seller;
  final String _myId = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final String _conversationId = conversationIdFor(
    listingId: widget.listing.id,
    firstUserId: _myId,
    secondUserId: _otherUser.id,
  );

  /// Live listing, to show "Réservé" / "Vendu" if it changed since.
  late final Stream<Listing?> _listing = watchListing(widget.listing.id);

  /// Null until we know the conversation exists: the security rules refuse
  /// to read messages of a conversation that was never created.
  Stream<List<ChatMessage>>? _messages;
  Stream<ChatThread?>? _conversation;
  int _limit = 50;
  String? _lastMarkedId;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _openConversation();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _openConversation() async {
    var exists = false;
    try {
      exists = await conversationExists(_conversationId);
    } catch (_) {
      // Offline or not allowed: show the empty chat, sending will report it.
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (exists) _listenToMessages();
    });
  }

  void _listenToMessages() {
    _conversation ??= watchConversation(_conversationId);
    _messages = watchMessages(_conversationId, limit: _limit).map((list) {
      _markReadIfNeeded(list);
      return list;
    });
  }

  /// "Voir les messages précédents": 50 more each time.
  void _loadOlder() => setState(() {
    _limit += 50;
    _listenToMessages();
  });

  /// When a new message from the other person arrives, save that I saw it.
  void _markReadIfNeeded(List<ChatMessage> newestFirst) {
    if (newestFirst.isEmpty) return;
    final newest = newestFirst.first;
    if (newest.senderId == _myId || newest.id == _lastMarkedId) return;
    _lastMarkedId = newest.id;
    markConversationRead(_conversationId).catchError((_) {});
  }

  Future<void> _send(String text) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      await sendChatMessage(
        listing: widget.listing,
        otherUser: _otherUser,
        text: text,
      );
      _input.clear();
      // The first message creates the conversation: start listening now.
      if (mounted && _messages == null) setState(_listenToMessages);
    } on AuthException catch (error) {
      if (mounted) {
        showActionFeedback(
          context,
          message: error.message,
          tone: ActionFeedbackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openOfferSheet() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MakeOfferSheet(listing: widget.listing),
  );

  @override
  Widget build(BuildContext context) {
    final iAmSeller = widget.listing.seller.id == _myId;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Avatar(user: _otherUser, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _otherUser.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        actions: [_ChatMenu(listing: widget.listing, otherUser: _otherUser)],
      ),
      body: Column(
        children: [
          StreamBuilder<Listing?>(
            stream: _listing,
            builder: (_, snapshot) => _ListingSummary(
              listing: snapshot.data ?? widget.listing,
              deleted: snapshot.hasData && snapshot.data == null,
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.unfocus,
              child: _buildMessages(),
            ),
          ),
          ChatComposer(
            controller: _input,
            focusNode: _focus,
            onSend: _send,
            isSending: _sending,
            // Only the buyer can make an offer or use the quick questions.
            onOffer: iAmSeller ? null : _openOfferSheet,
            quickReplies: iAmSeller
                ? const []
                : const ['Toujours disponible ?', 'On se voit sur le campus ?'],
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final messages = _messages;
    if (messages == null) return _EmptyChat(person: _otherUser);

    return StreamBuilder<List<ChatMessage>>(
      stream: messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Text(
                'Impossible de charger la conversation. Vérifie ta connexion puis réessaie.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snapshot.data!;
        if (list.isEmpty) return _EmptyChat(person: _otherUser);
        return StreamBuilder<ChatThread?>(
          stream: _conversation,
          builder: (_, thread) => _MessageList(
            newestFirst: list,
            myId: _myId,
            otherUser: _otherUser,
            otherReadAt: thread.data?.readTimeOf(_otherUser.id) ?? DateTime(0),
            onLoadOlder: list.length >= _limit ? _loadOlder : null,
          ),
        );
      },
    );
  }
}

/// The "..." menu of the chat: profile, listing, report.
class _ChatMenu extends StatelessWidget {
  const _ChatMenu({required this.listing, required this.otherUser});

  final Listing listing;
  final UserProfile otherUser;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Options de la conversation',
    icon: const Icon(Icons.more_horiz_rounded),
    onSelected: (value) {
      switch (value) {
        case 'profile':
          go(context, ProfilePage(user: otherUser));
        case 'listing':
          go(context, ListingDetailScreen(item: listing));
        case 'report':
          go(
            context,
            ReportScreen(
              target: ReportTarget(
                type: ReportTargetType.profile,
                id: otherUser.id,
                ownerId: otherUser.id,
                label: otherUser.name,
              ),
            ),
          );
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'profile', child: Text('Voir le profil')),
      PopupMenuItem(value: 'listing', child: Text('Voir l’annonce')),
      PopupMenuItem(
        value: 'report',
        child: Text('Signaler', style: TextStyle(color: Color(0xFFE8505B))),
      ),
    ],
  );
}

/// The listing the conversation is about, at the top of the chat.
class _ListingSummary extends StatelessWidget {
  const _ListingSummary({required this.listing, this.deleted = false});

  final Listing listing;
  final bool deleted;

  String? get _statusLabel => deleted
      ? 'Annonce supprimée'
      : switch (listing.status) {
          ListingStatus.reserved => 'Réservé',
          ListingStatus.sold => 'Vendu',
          ListingStatus.draft => 'Indisponible',
          ListingStatus.active => null,
        };

  @override
  Widget build(BuildContext context) {
    final remote = listing.image.startsWith('http');
    const fallback = ColoredBox(
      color: AppColors.field,
      child: Icon(Icons.inventory_2_outlined, color: AppColors.muted),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          onTap: deleted
              ? null
              : () => go(context, ListingDetailScreen(item: listing)),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 52,
              height: 52,
              child: remote
                  ? Image.network(
                      listing.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : Image.asset(
                      listing.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    ),
            ),
          ),
          title: Text(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          subtitle: Row(
            children: [
              PriceText(value: listing.price, size: 16),
              if (_statusLabel != null) ...[
                const SizedBox(width: 8),
                Text(
                  _statusLabel!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

/// The messages, drawn from the bottom up (`reverse: true`) so the newest
/// message is always visible. Messages from the same person sent less than
/// 2 minutes apart are grouped; a date label starts each new day.
class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.newestFirst,
    required this.myId,
    required this.otherUser,
    required this.otherReadAt,
    this.onLoadOlder,
  });

  final List<ChatMessage> newestFirst;
  final String myId;
  final UserProfile otherUser;
  final DateTime otherReadAt;

  /// Null when there is nothing older to load.
  final VoidCallback? onLoadOlder;

  static bool _sameGroup(ChatMessage? a, ChatMessage? b) =>
      a != null &&
      b != null &&
      a.senderId == b.senderId &&
      a.sentAt.difference(b.sentAt).abs() < const Duration(minutes: 2);

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < newestFirst.length; i++) {
      final message = newestFirst[i];
      final newer = i > 0 ? newestFirst[i - 1] : null;
      final older = i < newestFirst.length - 1 ? newestFirst[i + 1] : null;
      items.add(
        MessageBubble(
          message: message,
          mine: message.senderId == myId,
          sender: otherUser,
          firstInGroup: !_sameGroup(message, older),
          lastInGroup: !_sameGroup(message, newer),
          seen: !message.sentAt.isAfter(otherReadAt),
        ),
      );
      // In a reversed list, "after" in the list means "above" on screen.
      if (older == null || !isSameDay(older.sentAt, message.sentAt)) {
        items.add(DaySeparator(label: dayLabel(message.sentAt)));
      }
    }
    if (onLoadOlder != null) {
      items.add(
        Center(
          child: TextButton(
            onPressed: onLoadOlder,
            child: const Text('Voir les messages précédents'),
          ),
        ),
      );
    }
    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      children: items,
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.person});

  final UserProfile person;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Avatar(user: person, size: 64),
          const SizedBox(height: 14),
          Text(
            'Écris à ${person.name.split(' ').first}',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 5),
          const Text(
            'Pose une question sur cette annonce.\n'
            'Ne partage jamais tes informations bancaires.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:nineach/core/auth/auth_repository.dart';
import 'package:nineach/core/navigation/app_navigation.dart';
import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/features/listing/listing_detail_screen.dart';
import 'package:nineach/features/listing/widgets/offer_sheet.dart';
import 'package:nineach/features/messages/data/firebase_chat_repository.dart';
import 'package:nineach/features/messages/widgets/chat_composer.dart';
import 'package:nineach/features/messages/widgets/message_bubble.dart';
import 'package:nineach/features/profile/profile_screen.dart';
import 'package:nineach/models/marketplace_models.dart';
import 'package:nineach/shared/widgets/action_feedback.dart';
import 'package:nineach/shared/widgets/avatar.dart';
import 'package:nineach/shared/widgets/price_text.dart';

const int safetyNoticeMessageLimit = 10;

class FirebaseChatScreen extends StatefulWidget {
  const FirebaseChatScreen({super.key, required this.listing, this.thread});

  final Listing listing;
  final ChatThread? thread;

  @override
  State<FirebaseChatScreen> createState() => _FirebaseChatScreenState();
}

class _FirebaseChatScreenState extends State<FirebaseChatScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final FirebaseChatRepository _repository;
  late bool _conversationExists = widget.thread != null;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _repository = FirebaseChatRepository();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send(String value) async {
    if (_sending) return;
    final text = normalizeChatText(value);
    if (text == null) {
      showActionFeedback(
        context,
        message: 'Écris un message de 1 à 2 000 caractères.',
        tone: ActionFeedbackTone.error,
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await HapticFeedback.lightImpact();
      await _repository.sendText(listing: widget.listing, text: text);
      if (!mounted) return;
      _input.clear();
      setState(() => _conversationExists = true);
    } on AuthException catch (error) {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: error.message,
        tone: ActionFeedbackTone.error,
      );
    } on FirebaseException {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Impossible d’envoyer le message. Vérifie ta connexion et réessaie.',
        tone: ActionFeedbackTone.error,
      );
    } on Object {
      if (!mounted) return;
      showActionFeedback(
        context,
        message: 'Impossible d’envoyer le message. Réessaie dans un instant.',
        tone: ActionFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showAttachmentPanel() async {
    await HapticFeedback.selectionClick();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showImageAvailabilityMessage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.pop(sheetContext);
                _showImageAvailabilityMessage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.handshake_outlined),
              title: const Text('Envoyer une offre'),
              onTap: () {
                Navigator.pop(sheetContext);
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => OfferSheet(listing: widget.listing),
                );
              },
            ),
            ListTile(
              title: const Center(child: Text('Annuler')),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );
  }

  void _showImageAvailabilityMessage() {
    if (!mounted) return;
    showActionFeedback(
      context,
      message: 'L’envoi de photos sera activé dès la configuration sécurisée de Firebase Storage.',
      tone: ActionFeedbackTone.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Connecte-toi pour ouvrir une conversation.')),
      );
    }
    final otherUser = widget.thread?.otherUser ?? widget.listing.seller;
    final conversationId = _repository.conversationIdForListing(widget.listing);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: _ChatHeader(otherUser: otherUser, listing: widget.listing),
      body: Column(
        children: [
          _ListingSummary(listing: widget.listing),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.unfocus,
              child: _conversationExists
                  ? StreamBuilder<List<FirestoreChatMessage>>(
                      stream: _repository.watchMessages(conversationId),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const _ChatError();
                        }
                        if (!snapshot.hasData) return const _ChatSkeleton();
                        final messages = snapshot.data!;
                        if (messages.isEmpty) {
                          return _EmptyFirebaseChat(person: otherUser);
                        }
                        return _RealtimeMessageList(
                          messages: messages,
                          currentUserId: currentUser.uid,
                          otherUser: otherUser,
                        );
                      },
                    )
                  : _EmptyFirebaseChat(person: otherUser),
            ),
          ),
          if (!_conversationExists)
            const _SafetyNotice()
          else
            StreamBuilder<List<FirestoreChatMessage>>(
              stream: _repository.watchMessages(conversationId),
              builder: (_, snapshot) =>
                  (snapshot.data?.length ?? 0) < safetyNoticeMessageLimit
                  ? const _SafetyNotice()
                  : const SizedBox.shrink(),
            ),
          ChatComposer(
            controller: _input,
            focusNode: _focus,
            onSend: _sending ? (_) {} : _send,
            onAttachment: _showAttachmentPanel,
            onCamera: _showImageAvailabilityMessage,
            isSending: _sending,
            quickReplies: const [
              'Toujours disponible ?',
              'On se voit sur le campus ?',
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget implements PreferredSizeWidget {
  const _ChatHeader({required this.otherUser, required this.listing});

  final UserProfile otherUser;
  final Listing listing;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 68,
    titleSpacing: 8,
    leadingWidth: 60,
    leading: Padding(
      padding: const EdgeInsets.only(left: 8),
      child: _HeaderButton(
        tooltip: 'Retour',
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.maybePop(context),
      ),
    ),
    title: Row(
      children: [
        Avatar(user: otherUser, size: 38, online: true),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                otherUser.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                'En ligne',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    actions: [
      Padding(
        padding: const EdgeInsets.only(right: 8),
        child: PopupMenuButton<_ChatMenuAction>(
          tooltip: 'Options de la conversation',
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (value) => _handleMenu(context, value),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _ChatMenuAction.profile,
              child: Text('Voir le profil'),
            ),
            PopupMenuItem(
              value: _ChatMenuAction.listing,
              child: Text('Voir l’annonce'),
            ),
            PopupMenuItem(
              value: _ChatMenuAction.mute,
              child: Text('Mettre en sourdine'),
            ),
            PopupMenuItem(
              value: _ChatMenuAction.report,
              child: Text(
                'Signaler',
                style: TextStyle(color: Color(0xFFE8505B)),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  void _handleMenu(BuildContext context, _ChatMenuAction action) {
    switch (action) {
      case _ChatMenuAction.profile:
        go(context, ProfilePage(user: otherUser));
      case _ChatMenuAction.listing:
        go(context, ListingDetailScreen(item: listing));
      case _ChatMenuAction.mute:
        showActionFeedback(
          context,
          message: 'Les notifications de cette conversation seront bientôt configurables.',
          tone: ActionFeedbackTone.info,
        );
      case _ChatMenuAction.report:
        showActionFeedback(
          context,
          message: 'Le signalement sera disponible après la mise en place de la modération.',
          tone: ActionFeedbackTone.info,
        );
    }
  }
}

enum _ChatMenuAction { profile, listing, mute, report }

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      backgroundColor: AppColors.surface,
      minimumSize: const Size.square(44),
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: .08),
    ),
  );
}

class _ListingSummary extends StatelessWidget {
  const _ListingSummary({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final available = listing.isAvailable;
    final remote = Uri.tryParse(listing.image)?.hasScheme == true;
    return Semantics(
      button: available,
      label:
          'Voir l’annonce ${listing.title}, ${listing.price.toStringAsFixed(0)} dinars',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          elevation: 2,
          shadowColor: AppColors.ink.withValues(alpha: .06),
          child: InkWell(
            onTap: available
                ? () => go(context, ListingDetailScreen(item: listing))
                : null,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 62,
                      height: 62,
                      child: remote
                          ? Image.network(
                              listing.image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const _ListingImageFallback(),
                            )
                          : Image.asset(
                              listing.image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const _ListingImageFallback(),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        PriceText(value: listing.price, size: 17),
                        const SizedBox(height: 5),
                        _AvailabilityPill(available: available),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ListingImageFallback extends StatelessWidget {
  const _ListingImageFallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.field,
    child: Icon(Icons.inventory_2_outlined, color: AppColors.muted),
  );
}

class _AvailabilityPill extends StatelessWidget {
  const _AvailabilityPill({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: available ? AppColors.accentSoft : AppColors.field,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      available ? 'Disponible' : 'Indisponible',
      style: TextStyle(
        color: available ? AppColors.accentDark : AppColors.muted,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _RealtimeMessageList extends StatelessWidget {
  const _RealtimeMessageList({
    required this.messages,
    required this.currentUserId,
    required this.otherUser,
  });

  final List<FirestoreChatMessage> messages;
  final String currentUserId;
  final UserProfile otherUser;

  @override
  Widget build(BuildContext context) {
    final widgets = <Widget>[];
    for (var index = 0; index < messages.length; index++) {
      final message = messages[index];
      final previous = index == 0 ? null : messages[index - 1];
      final next = index == messages.length - 1 ? null : messages[index + 1];
      if (previous == null ||
          !isSameDay(previous.createdAt, message.createdAt)) {
        widgets.add(DaySeparator(label: dayLabel(message.createdAt)));
      }
      final chatMessage = ChatMessage(
        id: message.id,
        conversationId: '',
        senderId: message.senderId,
        text: message.text,
        sentAt: message.createdAt,
      );
      final sameAsPrevious =
          previous != null &&
          previous.senderId == message.senderId &&
          message.createdAt.difference(previous.createdAt).abs() <
              const Duration(minutes: 2);
      final sameAsNext =
          next != null &&
          next.senderId == message.senderId &&
          next.createdAt.difference(message.createdAt).abs() <
              const Duration(minutes: 2);
      widgets.add(
        MessageBubble(
          message: chatMessage,
          mine: message.senderId == currentUserId,
          sender: otherUser,
          firstInGroup: !sameAsPrevious,
          lastInGroup: !sameAsNext,
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      children: widgets,
    );
  }
}

class _SafetyNotice extends StatelessWidget {
  const _SafetyNotice();

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Conseil de sécurité : ne partagez jamais vos informations bancaires.',
    child: Padding(
      padding: EdgeInsets.fromLTRB(18, 4, 18, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shield_outlined, size: 14, color: AppColors.accent),
          SizedBox(width: 5),
          Text(
            'Ne partagez jamais vos informations bancaires.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyFirebaseChat extends StatelessWidget {
  const _EmptyFirebaseChat({required this.person});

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
          const Text(
            'Commencez la conversation',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          const SizedBox(height: 5),
          const Text(
            'Posez une question sur cette annonce.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(14),
    children: const [
      Align(
        alignment: Alignment.centerLeft,
        child: _SkeletonBubble(width: 190),
      ),
      SizedBox(height: 12),
      Align(
        alignment: Alignment.centerRight,
        child: _SkeletonBubble(width: 140),
      ),
      SizedBox(height: 12),
      Align(
        alignment: Alignment.centerLeft,
        child: _SkeletonBubble(width: 220),
      ),
    ],
  );
}

class _SkeletonBubble extends StatelessWidget {
  const _SkeletonBubble({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 54,
    decoration: BoxDecoration(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(18),
    ),
  );
}

class _ChatError extends StatelessWidget {
  const _ChatError();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(28),
      child: Text(
        'Impossible de charger la conversation. Vérifie ta connexion puis réessaie.',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

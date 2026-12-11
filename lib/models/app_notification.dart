import 'package:nineach/models/chat.dart';

enum NotificationKind {
  offerReceived,
  offerAnswered,
  message,
  priceDrop,
  reviewReceived,
}

/// One line of the notifications screen. Built by AppController from the
/// live offers and conversations (nothing extra is stored in Firestore).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.listingId,
    this.thread,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? listingId;

  /// For a message: the conversation to open.
  final ChatThread? thread;
}

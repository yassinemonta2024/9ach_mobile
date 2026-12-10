import 'package:nineach/models/listing.dart';
import 'package:nineach/models/user_profile.dart';

/// A one-to-one conversation between the current user and [person] about a
/// single [listing].
class Conversation {
  const Conversation({
    required this.id,
    required this.person,
    required this.listing,
  });
  final String id;
  final UserProfile person;
  final Listing listing;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.read = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final bool read;

  ChatMessage copyWith({bool? read}) => ChatMessage(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    text: text,
    sentAt: sentAt,
    read: read ?? this.read,
  );
}

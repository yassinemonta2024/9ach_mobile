enum ListingCondition { newItem, veryGood, good, used }

enum ListingStatus { active, reserved, sold, draft }

enum OfferStatus { sent, countered, accepted, rejected, withdrawn }

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.initials,
    required this.school,
    required this.field,
    required this.location,
    this.rating = 0,
    this.reviewCount = 0,
  });
  final String id, name, initials, school, field, location;
  final double rating;
  final int reviewCount;
}

class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.condition,
    required this.location,
    required this.image,
    required this.seller,
    this.description = '',
    this.status = ListingStatus.active,
    this.isPopular = false,
    this.previousPrice,
    this.isNegotiable = true,
    this.publishedAt,
    this.brand,
    this.specifications = const {},
  });
  final String id, title, category, location, image, description;
  final double price;
  final ListingCondition condition;
  final ListingStatus status;
  final UserProfile seller;
  final bool isPopular;
  final double? previousPrice;
  final bool isNegotiable;
  final DateTime? publishedAt;
  final String? brand;
  final Map<String, String> specifications;

  bool get isAvailable => status == ListingStatus.active;
  bool get hasPriceDrop => previousPrice != null && previousPrice! > price;

  Listing copyWith({
    ListingStatus? status,
    double? price,
    double? previousPrice,
  }) => Listing(
    id: id,
    title: title,
    price: price ?? this.price,
    category: category,
    condition: condition,
    location: location,
    image: image,
    seller: seller,
    description: description,
    status: status ?? this.status,
    isPopular: isPopular,
    previousPrice: previousPrice ?? this.previousPrice,
    isNegotiable: isNegotiable,
    publishedAt: publishedAt,
    brand: brand,
    specifications: specifications,
  );
}

class Offer {
  const Offer({
    required this.id,
    required this.listingId,
    required this.buyerId,
    required this.amount,
    required this.createdAt,
    this.message = '',
    this.status = OfferStatus.sent,
  });

  final String id;
  final String listingId;
  final String buyerId;
  final double amount;
  final String message;
  final DateTime createdAt;
  final OfferStatus status;

  Offer copyWith({OfferStatus? status, double? amount}) => Offer(
    id: id,
    listingId: listingId,
    buyerId: buyerId,
    amount: amount ?? this.amount,
    message: message,
    createdAt: createdAt,
    status: status ?? this.status,
  );
}

class MarketplaceReview {
  const MarketplaceReview({
    required this.id,
    required this.listingId,
    required this.authorId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  final String id;
  final String listingId;
  final String authorId;
  final int rating;
  final String comment;
  final DateTime createdAt;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.listingId,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? listingId;
  final bool read;

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    title: title,
    body: body,
    createdAt: createdAt,
    listingId: listingId,
    read: read ?? this.read,
  );
}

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

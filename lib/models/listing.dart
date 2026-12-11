import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nineach/models/user_profile.dart';

enum ListingCondition { newItem, veryGood, good, used }

enum ListingStatus { active, reserved, sold, draft }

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
    this.updatedAt,
    this.brand,
    this.specifications = const {},
    List<String> images = const [],
  })
    // A private field cannot be a named initializing formal.
    // ignore: prefer_initializing_formals
    : _images = images;

  /// Most listings have one photo; up to [maxListingPhotos] are allowed.
  static const maxListingPhotos = 5;

  final String id, title, category, location, image, description;
  final List<String> _images;

  /// Every photo, cover first ([image] is always the first one).
  List<String> get images => _images.isEmpty
      ? [if (image.isNotEmpty) image]
      : [image, ..._images.where((url) => url != image)];
  final DateTime? updatedAt;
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

  /// Chapitre 5 §4 — builds a Listing from a JSON map.
  ///
  /// The map is a Firestore listing document (`doc.data()`); the document ID
  /// is passed in the map under `id`:
  /// `Listing.fromJson({...doc.data(), 'id': doc.id})`.
  factory Listing.fromJson(Map<String, dynamic> json) {
    final sellerName = _text(json['sellerName'], fallback: 'Membre 9ach');
    final location = _text(json['location'], fallback: 'Campus');
    final cover = _text(json['imageUrl']);
    final gallery = json['imageUrls'] is List
        ? (json['imageUrls'] as List)
              .whereType<String>()
              .map((url) => url.trim())
              .where((url) => url.isNotEmpty)
              .toList()
        : <String>[];
    final previous = _number(json['previousPriceTnd']);
    final price = _number(json['priceTnd']);
    return Listing(
      id: _text(json['id']),
      title: _text(json['title'], fallback: 'Article sans titre'),
      price: price,
      previousPrice: previous > price ? previous : null,
      category: _text(json['category'], fallback: 'Autres'),
      condition: conditionFromJson(json['condition']),
      location: location,
      image: cover.isNotEmpty ? cover : (gallery.isEmpty ? '' : gallery.first),
      images: gallery,
      updatedAt: _date(json['updatedAt']),
      seller: UserProfile(
        id: _text(json['sellerId'], fallback: 'seller-inconnu'),
        name: sellerName,
        initials: initialsFor(sellerName),
        // Copy of the seller's institution; '' on listings published
        // before it was stored (publicProfiles stays the full source).
        school: _text(json['sellerSchool']),
        field: _text(json['sellerField']),
        location: location,
      ),
      description: _text(json['description']),
      status: _statusFromJson(json['status']),
      publishedAt: _date(json['publishedAt']),
    );
  }

  /// Same listing with another seller snapshot (e.g. enriched with the live
  /// public profile: institution, photo, computed rating).
  Listing copyWith({UserProfile? seller}) => Listing(
    id: id,
    title: title,
    price: price,
    category: category,
    condition: condition,
    location: location,
    image: image,
    seller: seller ?? this.seller,
    description: description,
    status: status,
    isPopular: isPopular,
    previousPrice: previousPrice,
    isNegotiable: isNegotiable,
    publishedAt: publishedAt,
    updatedAt: updatedAt,
    brand: brand,
    specifications: specifications,
    images: _images,
  );

  /// Chapitre 5 §6 — the opposite of fromJson: the fields saved in the
  /// `listings` collection (dates are added by the repository).
  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'description': description.trim(),
    'imageUrl': image,
    if (images.length > 1) 'imageUrls': images,
    'priceTnd': price,
    'category': category,
    'condition': conditionToJson(condition),
    'sellerId': seller.id,
    'sellerName': seller.name,
    'sellerField': seller.field,
    if (seller.school.trim().isNotEmpty) 'sellerSchool': seller.school.trim(),
    'location': location,
    'status': status.name,
  };
}

/// The condition labels stored in Firestore.
String conditionToJson(ListingCondition condition) => switch (condition) {
  ListingCondition.newItem => 'Neuf',
  ListingCondition.veryGood => 'Très bon état',
  ListingCondition.good => 'Bon état',
  ListingCondition.used => 'Utilisé',
};

ListingCondition conditionFromJson(Object? value) => switch (value) {
  'Neuf' => ListingCondition.newItem,
  'Très bon état' => ListingCondition.veryGood,
  'Comme neuf' => ListingCondition.veryGood,
  'Bon état' => ListingCondition.good,
  'Utilisé' => ListingCondition.used,
  _ => ListingCondition.good,
};

ListingStatus _statusFromJson(Object? value) => switch (value) {
  'reserved' => ListingStatus.reserved,
  'sold' => ListingStatus.sold,
  'draft' => ListingStatus.draft,
  _ => ListingStatus.active,
};

String _text(Object? value, {String fallback = ''}) {
  final text = value is String ? value.trim() : '';
  return text.isEmpty ? fallback : text;
}

double _number(Object? value) => switch (value) {
  num() => value.toDouble(),
  String() => double.tryParse(value) ?? 0,
  _ => 0,
};

/// Firestore returns a Timestamp; plain JSON would give a String.
DateTime? _date(Object? value) => switch (value) {
  Timestamp() => value.toDate(),
  DateTime() => value,
  String() => DateTime.tryParse(value),
  _ => null,
};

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

  /// Chapitre 5 §4 — builds a Listing from a JSON map.
  ///
  /// The map is a Firestore listing document (`doc.data()`); the document ID
  /// is passed in the map under `id`:
  /// `Listing.fromJson({...doc.data(), 'id': doc.id})`.
  factory Listing.fromJson(Map<String, dynamic> json) {
    final sellerName = _text(json['sellerName'], fallback: 'Membre 9ach');
    final location = _text(json['location'], fallback: 'Campus');
    return Listing(
      id: _text(json['id']),
      title: _text(json['title'], fallback: 'Article sans titre'),
      price: _number(json['priceTnd']),
      category: _text(json['category'], fallback: 'Autres'),
      condition: conditionFromJson(json['condition']),
      location: location,
      image: _text(json['imageUrl']),
      seller: UserProfile(
        id: _text(json['sellerId'], fallback: 'seller-inconnu'),
        name: sellerName,
        initials: initialsFor(sellerName),
        school: '', // not stored on the listing; see publicProfiles
        field: _text(json['sellerField']),
        location: location,
      ),
      description: _text(json['description']),
      status: _statusFromJson(json['status']),
      publishedAt: _date(json['publishedAt']),
    );
  }

  /// Chapitre 5 §6 — the opposite of fromJson: the fields saved in the
  /// `listings` collection (dates are added by the repository).
  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'description': description.trim(),
    'imageUrl': image,
    'priceTnd': price,
    'category': category,
    'condition': conditionToJson(condition),
    'sellerId': seller.id,
    'sellerName': seller.name,
    'sellerField': seller.field,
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

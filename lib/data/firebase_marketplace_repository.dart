import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:nineach/core/firebase/firebase_services.dart';
import 'package:nineach/models/marketplace_models.dart';

class FirebaseMarketplaceRepository {
  FirebaseMarketplaceRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? nineachFirestore;

  final FirebaseFirestore _firestore;

  Future<List<Listing>> fetchActiveListings() async {
    final snapshot = await _firestore
        .collection('listings')
        .where('status', isEqualTo: 'active')
        .orderBy('publishedAt', descending: true)
        .limit(180)
        .get();

    return snapshot.docs
        .map((document) => listingFromFirestore(document.id, document.data()))
        .toList(growable: false);
  }

  Stream<List<Listing>> watchActiveListings() => _firestore
      .collection('listings')
      .where('status', isEqualTo: 'active')
      .orderBy('publishedAt', descending: true)
      .limit(180)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (document) => listingFromFirestore(document.id, document.data()),
            )
            .toList(growable: false),
      );
}

Listing listingFromFirestore(String id, Map<String, dynamic> data) {
  final sellerName = _text(data['sellerName'], fallback: 'Membre 9ach');
  return Listing(
    id: id,
    title: _text(data['title'], fallback: 'Article sans titre'),
    price: _number(data['priceTnd']),
    category: _text(data['category'], fallback: 'Autres'),
    condition: _conditionFor(data['condition']),
    location: _text(data['location'], fallback: 'Campus'),
    image: _text(data['imageUrl']),
    seller: UserProfile(
      id: _text(data['sellerId'], fallback: 'seller-inconnu'),
      name: sellerName,
      initials: _initials(sellerName),
      school: 'Université de Tunis',
      field: _text(data['sellerField'], fallback: 'Membre 9ach'),
      location: _text(data['location'], fallback: 'Campus'),
    ),
    description: _text(data['description']),
    status: _statusFor(data['status']),
    publishedAt: (data['publishedAt'] as Timestamp?)?.toDate(),
  );
}

String _text(Object? value, {String fallback = ''}) {
  final text = value is String ? value.trim() : '';
  return text.isEmpty ? fallback : text;
}

double _number(Object? value) => switch (value) {
  num() => value.toDouble(),
  String() => double.tryParse(value) ?? 0,
  _ => 0,
};

ListingCondition _conditionFor(Object? value) => switch (value) {
  'Neuf' => ListingCondition.newItem,
  'Très bon état' => ListingCondition.veryGood,
  'Comme neuf' => ListingCondition.veryGood,
  'Bon état' => ListingCondition.good,
  'Utilisé' => ListingCondition.used,
  _ => ListingCondition.good,
};

ListingStatus _statusFor(Object? value) => switch (value) {
  'reserved' => ListingStatus.reserved,
  'sold' => ListingStatus.sold,
  'draft' => ListingStatus.draft,
  _ => ListingStatus.active,
};

String _initials(String name) {
  final words = name.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final letters = words.take(2).map((word) => word[0].toUpperCase()).join();
  return letters.isEmpty ? '9A' : letters;
}

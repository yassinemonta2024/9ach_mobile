import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/firebase_marketplace_repository.dart';
import 'package:nineach/models/marketplace_models.dart';

void main() {
  test('maps a seeded Firestore listing to the existing marketplace model', () {
    final listing = listingFromFirestore('seed-listing-B012345678', {
      'title': 'Casque audio compact',
      'description': 'Article vérifié pour une remise sur campus.',
      'imageUrl': 'https://images.example.test/casque.jpg',
      'priceTnd': 85.5,
      'category': 'Tech',
      'condition': 'Comme neuf',
      'sellerId': 'firebase-user-yasmine',
      'sellerName': 'Yasmine Ben Salem',
      'sellerField': 'Architecture',
      'location': 'El Manar',
      'status': 'active',
    });

    expect(listing.id, 'seed-listing-B012345678');
    expect(listing.image, 'https://images.example.test/casque.jpg');
    expect(listing.price, 85.5);
    expect(listing.condition, ListingCondition.veryGood);
    expect(listing.seller.id, 'firebase-user-yasmine');
    expect(listing.seller.initials, 'YB');
  });
}

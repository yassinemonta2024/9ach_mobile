import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/models/models.dart';

void main() {
  test('maps a seeded Firestore listing to the existing marketplace model', () {
    final listing = Listing.fromJson({
      'id': 'seed-listing-B012345678',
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

  test('toJson writes the fields fromJson reads back', () {
    final original = Listing.fromJson({
      'id': 'l1',
      'title': 'Lampe',
      'priceTnd': 45,
      'category': 'Logement',
      'condition': 'Bon état',
      'sellerId': 'u1',
      'sellerName': 'Hana Ben Ali',
      'sellerField': 'Architecture',
      'location': 'Campus',
      'imageUrl': 'assets/images/desk_lamp.png',
      'status': 'active',
    });
    final json = original.toJson();
    expect(json['condition'], 'Bon état');
    expect(json['status'], 'active');
    final copy = Listing.fromJson({...json, 'id': 'l1'});
    expect(copy.title, original.title);
    expect(copy.price, original.price);
    expect(copy.seller.id, 'u1');
    // Older listings have no institution: it stays out of the JSON.
    expect(json.containsKey('sellerSchool'), isFalse);
    expect(copy.seller.school, '');
  });

  test('the seller institution round-trips through sellerSchool', () {
    final listing = Listing.fromJson({
      'id': 'l2',
      'title': 'Vélo',
      'priceTnd': 120,
      'sellerId': 'u2',
      'sellerName': 'Adem Trabelsi',
      'sellerSchool': ' Université de Sousse ',
    });
    expect(listing.seller.school, 'Université de Sousse');
    expect(listing.toJson()['sellerSchool'], 'Université de Sousse');
  });
}

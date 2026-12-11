import 'package:flutter_test/flutter_test.dart';

import '../support/test_data.dart';

import 'package:nineach/models/models.dart';
import 'package:nineach/services/search_service.dart';

void main() {
  final listings = TestData.listings;

  test('search normalizes French accents and ignores unavailable listings', () {
    final results = MarketplaceSearch.search(
      listings,
      query: 'calcuLATRICE scientifique',
    );

    expect(results.map((item) => item.id), contains('calc'));
    expect(results.every((item) => item.isAvailable), isTrue);
  });

  test('institution filter is an exact match; empty means all', () {
    final insat = MarketplaceSearch.search(listings, institution: 'INSAT');
    expect(insat.map((item) => item.id), ['laptop']);

    // "Université de Tunis" must not match a longer name that contains it.
    final manar = MarketplaceSearch.search(
      listings,
      institution: 'Université de Tunis El Manar',
    );
    expect(manar, isEmpty);
    expect(
      MarketplaceSearch.search(listings, institution: 'université de tunis'),
      isEmpty,
    );

    final all = MarketplaceSearch.search(listings, institution: '');
    expect(all.map((item) => item.id), ['calc', 'laptop', 'lamp']);
  });

  test('keywords also match the description; every word must match', () {
    // "révisions" is only in the lamp's description.
    expect(
      MarketplaceSearch.search(listings, query: 'revisions').map((l) => l.id),
      ['lamp'],
    );
    expect(MarketplaceSearch.search(listings, query: 'lampe laptop'), isEmpty);
  });

  test('price range, condition and sort', () {
    final cheap = MarketplaceSearch.search(
      listings,
      minPrice: 40,
      maxPrice: 100,
    );
    expect(cheap.map((l) => l.id), ['lamp']);

    final veryGood = MarketplaceSearch.search(
      listings,
      conditions: {ListingCondition.veryGood},
      sort: ListingSort.priceHighToLow,
    );
    expect(veryGood.map((l) => l.id), ['lamp', 'calc']);

    final ascending = MarketplaceSearch.search(
      listings,
      sort: ListingSort.priceLowToHigh,
    );
    expect(ascending.map((l) => l.price), [38, 45, 780]);
  });

  test('location filter matches the meeting place, accents ignored', () {
    expect(
      MarketplaceSearch.search(listings, location: 'el manar').map((l) => l.id),
      ['calc'],
    );
    expect(MarketplaceSearch.search(listings, location: ''), hasLength(3));
    // Most frequent places first; drafts are ignored.
    expect(MarketplaceSearch.locations(listings), [
      'El Manar',
      'Charguia',
      'La Marsa',
    ]);
  });

  test('suggestions prefer titles that start with the typed text', () {
    expect(MarketplaceSearch.suggestions(listings, 'la'), [
      'Laptop 14 pouces + sac',
      'Lampe de bureau ambrée',
      'Calculatrice scientifique',
    ]);
    expect(MarketplaceSearch.suggestions(listings, 'l'), isEmpty);
    // Drafts are never suggested.
    expect(MarketplaceSearch.suggestions(listings, 'algo'), isEmpty);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/mock_marketplace_repository.dart';
import 'package:nineach/services/recommendation_service.dart';

void main() {
  final listings = MockMarketplaceRepository.listings;

  test('search normalizes French accents and ignores unavailable listings', () {
    final results = MarketplaceDiscovery.search(
      listings,
      query: 'calcuLATRICE scientifique',
    );

    expect(results.map((item) => item.id), contains('calc'));
    expect(results.every((item) => item.isAvailable), isTrue);
  });

  test('recommendations exclude a buyer’s own and sold listings', () {
    final results = MarketplaceDiscovery.recommendations(
      listings,
      currentUserId: MockMarketplaceRepository.me.id,
      favoriteIds: const {'laptop'},
      viewedIds: const {'calc'},
      preferredCategories: const {'Tech'},
    );

    expect(results.map((item) => item.id), isNot(contains('notes')));
    expect(results.every((item) => item.isAvailable), isTrue);
    expect(results.first.id, 'laptop');
  });
}

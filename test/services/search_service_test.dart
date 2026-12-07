import 'package:flutter_test/flutter_test.dart';
import 'package:nineach/data/local/mock_data.dart';
import 'package:nineach/services/search_service.dart';

void main() {
  final listings = MockData.listings;

  test('search normalizes French accents and ignores unavailable listings', () {
    final results = MarketplaceSearch.search(
      listings,
      query: 'calcuLATRICE scientifique',
    );

    expect(results.map((item) => item.id), contains('calc'));
    expect(results.every((item) => item.isAvailable), isTrue);
  });
}

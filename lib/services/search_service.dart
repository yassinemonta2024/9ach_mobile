import 'package:nineach/models/models.dart';

/// Search over the listings already loaded in the app: text (accents
/// ignored), category, maximum price and campus. Pure logic, no database.
abstract final class MarketplaceSearch {
  static List<Listing> search(
    Iterable<Listing> listings, {
    String query = '',
    String? category,
    double? maxPrice,
    String? campus,
  }) {
    final normalizedQuery = _normalize(query);
    return listings.where((listing) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          _searchable(listing).contains(normalizedQuery);
      final matchesCategory = category == null || listing.category == category;
      final matchesPrice = maxPrice == null || listing.price <= maxPrice;
      final matchesCampus = campus == null || listing.location == campus;
      return listing.isAvailable &&
          matchesQuery &&
          matchesCategory &&
          matchesPrice &&
          matchesCampus;
    }).toList();
  }

  static String _searchable(Listing listing) => _normalize(
    '${listing.title} ${listing.category} ${listing.location} '
    '${listing.seller.name} ${listing.seller.school} ${listing.brand ?? ''}',
  );

  static String _normalize(String value) {
    const replacements = {
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ä': 'a',
      'ç': 'c',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'ë': 'e',
      'î': 'i',
      'ï': 'i',
      'ô': 'o',
      'ö': 'o',
      'ù': 'u',
      'û': 'u',
      'ü': 'u',
    };
    return value
        .toLowerCase()
        .split('')
        .map((char) => replacements[char] ?? char)
        .join();
  }
}

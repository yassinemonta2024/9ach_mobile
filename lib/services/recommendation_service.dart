import '../models/marketplace_models.dart';

/// Deterministic local ranking. The service has no persistence or network
/// dependency, so it can later be reused by a Firebase-backed repository.
abstract final class MarketplaceDiscovery {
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

  static List<Listing> recommendations(
    Iterable<Listing> listings, {
    required String currentUserId,
    Set<String> favoriteIds = const {},
    Set<String> viewedIds = const {},
    Set<String> preferredCategories = const {},
  }) {
    final candidates = listings
        .where(
          (listing) =>
              listing.isAvailable && listing.seller.id != currentUserId,
        )
        .toList();
    candidates.sort(
      (a, b) =>
          _score(
            b,
            favoriteIds: favoriteIds,
            viewedIds: viewedIds,
            preferredCategories: preferredCategories,
          ).compareTo(
            _score(
              a,
              favoriteIds: favoriteIds,
              viewedIds: viewedIds,
              preferredCategories: preferredCategories,
            ),
          ),
    );
    return candidates;
  }

  static int _score(
    Listing listing, {
    required Set<String> favoriteIds,
    required Set<String> viewedIds,
    required Set<String> preferredCategories,
  }) {
    var score = listing.isPopular ? 4 : 0;
    if (favoriteIds.contains(listing.id)) score += 12;
    if (viewedIds.contains(listing.id)) score += 6;
    if (preferredCategories.contains(listing.category)) score += 8;
    if (listing.hasPriceDrop) score += 3;
    return score;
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

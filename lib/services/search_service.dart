import 'package:nineach/models/models.dart';

/// Result order offered in the search filters.
enum ListingSort {
  newest('Plus récentes'),
  priceLowToHigh('Prix croissant'),
  priceHighToLow('Prix décroissant');

  const ListingSort(this.label);
  final String label;
}

/// Search over the listings already loaded in the app: text (accents
/// ignored, every word must appear in the title, description, category,
/// seller or brand), category, price range, condition and institution, then
/// sorted. Pure logic, no database.
abstract final class MarketplaceSearch {
  static List<Listing> search(
    Iterable<Listing> listings, {
    String query = '',
    String? category,
    double? minPrice,
    double? maxPrice,
    Set<ListingCondition> conditions = const {},
    String? institution,
    String? location,
    ListingSort sort = ListingSort.newest,
  }) {
    final place = _normalize(location?.trim() ?? '');
    final words = _normalize(query)
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    final results = listings.where((listing) {
      final text = _searchable(listing);
      return listing.isAvailable &&
          words.every(text.contains) &&
          (category == null || listing.category == category) &&
          (minPrice == null || listing.price >= minPrice) &&
          (maxPrice == null || listing.price <= maxPrice) &&
          (conditions.isEmpty || conditions.contains(listing.condition)) &&
          matchesInstitution(listing, institution) &&
          (place.isEmpty || _normalize(listing.location.trim()) == place);
    }).toList();
    DateTime date(Listing l) => l.publishedAt ?? DateTime(2000);
    switch (sort) {
      case ListingSort.newest:
        results.sort((a, b) => date(b).compareTo(date(a)));
      case ListingSort.priceLowToHigh:
        results.sort((a, b) => a.price.compareTo(b.price));
      case ListingSort.priceHighToLow:
        results.sort((a, b) => b.price.compareTo(a.price));
    }
    return results;
  }

  /// The meeting places of the available listings, most frequent first,
  /// for the « Localisation » filter.
  static List<String> locations(Iterable<Listing> listings, {int limit = 12}) {
    final counts = <String, int>{};
    for (final listing in listings.where((l) => l.isAvailable)) {
      final place = listing.location.trim();
      if (place.isEmpty) continue;
      counts[place] = (counts[place] ?? 0) + 1;
    }
    final sorted = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return sorted.take(limit).toList();
  }

  /// Up to [limit] listing titles that start with (or contain) what is being
  /// typed, for the suggestions under the search field.
  static List<String> suggestions(
    Iterable<Listing> listings,
    String typed, {
    int limit = 5,
  }) {
    final needle = _normalize(typed.trim());
    if (needle.length < 2) return const [];
    final starts = <String>{};
    final contains = <String>{};
    for (final listing in listings.where((l) => l.isAvailable)) {
      final title = _normalize(listing.title);
      if (title.startsWith(needle)) {
        starts.add(listing.title);
      } else if (title.contains(needle)) {
        contains.add(listing.title);
      }
    }
    return [...starts, ...contains].take(limit).toList();
  }

  /// Exact match on the seller's institution; null or '' means "all".
  static bool matchesInstitution(Listing listing, String? institution) =>
      institution == null ||
      institution.isEmpty ||
      listing.seller.school == institution;

  static String _searchable(Listing listing) => _normalize(
    '${listing.title} ${listing.description} ${listing.category} '
    '${listing.location} ${listing.seller.name} ${listing.seller.school} '
    '${listing.brand ?? ''}',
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

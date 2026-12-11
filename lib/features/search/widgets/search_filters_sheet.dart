import 'package:flutter/material.dart';

import 'package:nineach/core/theme/app_theme.dart';
import 'package:nineach/core/utils/formatters.dart';
import 'package:nineach/data/tunisian_institutions.dart';
import 'package:nineach/features/auth/university_picker_screen.dart';
import 'package:nineach/models/models.dart';
import 'package:nineach/services/search_service.dart';

/// Every filter of the search screen except the text and the category.
class SearchFilters {
  const SearchFilters({
    this.minPrice,
    this.maxPrice,
    this.conditions = const {},
    this.institution = '',
    this.location = '',
    this.sort = ListingSort.newest,
  });

  final double? minPrice;
  final double? maxPrice;
  final Set<ListingCondition> conditions;

  /// Exact institution name; '' means all.
  final String institution;

  /// Meeting place (city, area or campus); '' means everywhere.
  final String location;
  final ListingSort sort;

  /// Number of active filters, for the « Filtres (2) » badge.
  int get count =>
      (minPrice != null || maxPrice != null ? 1 : 0) +
      (conditions.isNotEmpty ? 1 : 0) +
      (institution.isNotEmpty ? 1 : 0) +
      (location.isNotEmpty ? 1 : 0) +
      (sort != ListingSort.newest ? 1 : 0);

  SearchFilters copyWith({
    double? Function()? minPrice,
    double? Function()? maxPrice,
    Set<ListingCondition>? conditions,
    String? institution,
    String? location,
    ListingSort? sort,
  }) => SearchFilters(
    minPrice: minPrice == null ? this.minPrice : minPrice(),
    maxPrice: maxPrice == null ? this.maxPrice : maxPrice(),
    conditions: conditions ?? this.conditions,
    institution: institution ?? this.institution,
    location: location ?? this.location,
    sort: sort ?? this.sort,
  );
}

/// Opens the filter panel; returns the new filters, or null if dismissed.
Future<SearchFilters?> showSearchFiltersSheet(
  BuildContext context, {
  required SearchFilters initial,
  required double highestPrice,
  required int Function(SearchFilters filters) countResults,
  List<String> locations = const [],
}) => showModalBottomSheet<SearchFilters>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _SearchFiltersSheet(
    initial: initial,
    highestPrice: highestPrice,
    countResults: countResults,
    locations: locations,
  ),
);

class _SearchFiltersSheet extends StatefulWidget {
  const _SearchFiltersSheet({
    required this.initial,
    required this.highestPrice,
    required this.countResults,
    required this.locations,
  });

  final SearchFilters initial;
  final List<String> locations;
  final double highestPrice;
  final int Function(SearchFilters filters) countResults;

  @override
  State<_SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<_SearchFiltersSheet> {
  late SearchFilters _filters = widget.initial;

  /// Slider top: the most expensive listing, rounded up to 50 DT.
  late final double _max = ((widget.highestPrice / 50).ceil() * 50)
      .clamp(50, 100000)
      .toDouble();

  RangeValues get _range => RangeValues(
    (_filters.minPrice ?? 0).clamp(0, _max),
    (_filters.maxPrice ?? _max).clamp(0, _max),
  );

  Future<void> _chooseInstitution() async {
    final picked = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => UniversityPickerScreen(
          title: 'Filtrer par établissement',
          selected: _filters.institution,
          allowAll: true,
        ),
      ),
    );
    if (picked != null) {
      setState(() => _filters = _filters.copyWith(institution: picked));
    }
  }

  static const _heading = TextStyle(fontSize: 15, fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    final range = _range;
    final results = widget.countResults(_filters);
    final institution = _filters.institution;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Filtres et tri',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _filters = const SearchFilters()),
                      child: const Text('Réinitialiser'),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  children: [
                    const Text('Trier par', style: _heading),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final sort in ListingSort.values)
                          ChoiceChip(
                            label: Text(sort.label),
                            selected: _filters.sort == sort,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(sort: sort),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: Text('Prix', style: _heading)),
                        Text(
                          '${price(range.start)} – ${price(range.end)}'
                          '${range.end >= _max ? '+' : ''}',
                          style: const TextStyle(
                            color: AppColors.accentDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    RangeSlider(
                      values: range,
                      max: _max,
                      divisions: (_max / 5).round().clamp(1, 400),
                      labels: RangeLabels(price(range.start), price(range.end)),
                      onChanged: (values) => setState(
                        () => _filters = _filters.copyWith(
                          minPrice: () =>
                              values.start <= 0 ? null : values.start,
                          maxPrice: () =>
                              values.end >= _max ? null : values.end,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('État', style: _heading),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final condition in ListingCondition.values)
                          FilterChip(
                            label: Text(conditionLabel(condition)),
                            selected: _filters.conditions.contains(condition),
                            onSelected: (on) => setState(() {
                              final next = {..._filters.conditions};
                              on ? next.add(condition) : next.remove(condition);
                              _filters = _filters.copyWith(conditions: next);
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text('Établissement du vendeur', style: _heading),
                    const SizedBox(height: 6),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.school_outlined,
                        color: AppColors.accent,
                      ),
                      title: Text(
                        institution.isEmpty
                            ? 'Tous les établissements'
                            : institutionNamed(institution)?.name ??
                                  institution,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _chooseInstitution,
                    ),
                    if (widget.locations.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text('Localisation', style: _heading),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Partout'),
                            selected: _filters.location.isEmpty,
                            onSelected: (_) => setState(
                              () => _filters = _filters.copyWith(location: ''),
                            ),
                          ),
                          for (final place in widget.locations)
                            ChoiceChip(
                              avatar: const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                              ),
                              label: Text(place),
                              selected: _filters.location == place,
                              onSelected: (_) => setState(
                                () => _filters = _filters.copyWith(
                                  location: _filters.location == place
                                      ? ''
                                      : place,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => Navigator.pop(context, _filters),
                  child: Text(
                    results == 0
                        ? 'Aucun résultat'
                        : 'Voir $results résultat${results > 1 ? 's' : ''}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

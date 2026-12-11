import 'package:nineach/models/models.dart';

String price(double value) => '${value.toStringAsFixed(0)} TND';

String conditionLabel(ListingCondition condition) => switch (condition) {
  ListingCondition.newItem => 'Neuf',
  ListingCondition.veryGood => 'Très bon état',
  ListingCondition.good => 'Bon état',
  ListingCondition.used => 'Utilisé',
};

const _frenchMonths = [
  'jan', 'fév', 'mar', 'avr', 'mai', 'juin', //
  'juil', 'août', 'sep', 'oct', 'nov', 'déc',
];

String shortDate(DateTime date) =>
    '${date.day} ${_frenchMonths[date.month - 1]}';

/// "12 nov. 2026" style: "12 nov 2026".
String fullDate(DateTime date) => '${shortDate(date)} ${date.year}';

String _two(int value) => value.toString().padLeft(2, '0');

/// "14:05"
String timeLabel(DateTime date) => '${_two(date.hour)}:${_two(date.minute)}';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Aujourd’hui", "Hier" or "12 nov" — for chat day separators.
String dayLabel(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  if (isSameDay(date, today)) return 'Aujourd’hui';
  if (isSameDay(date, today.subtract(const Duration(days: 1)))) return 'Hier';
  return shortDate(date);
}

/// Time for today, "Hier", otherwise a short date — for conversation lists.
String compactTimestamp(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  return isSameDay(date, today) ? timeLabel(date) : dayLabel(date, now: today);
}

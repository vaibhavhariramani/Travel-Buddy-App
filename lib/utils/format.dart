import 'package:intl/intl.dart';

String formatMoney(double amount, String currency, {bool compact = false}) {
  final format = compact
      ? NumberFormat.compactSimpleCurrency(name: currency)
      : NumberFormat.simpleCurrency(name: currency);
  return format.format(amount);
}

String formatDateRange(DateTime start, DateTime end) {
  final sameYear = start.year == end.year;
  final sameMonth = sameYear && start.month == end.month;
  if (sameMonth) {
    return '${DateFormat.MMMd().format(start)} – ${DateFormat.d().format(end)}, ${end.year}';
  }
  if (sameYear) {
    return '${DateFormat.MMMd().format(start)} – ${DateFormat.MMMd().format(end)}, ${end.year}';
  }
  return '${DateFormat.yMMMd().format(start)} – ${DateFormat.yMMMd().format(end)}';
}

String formatMinutes(int minutesOfDay) {
  final time = DateTime(2000, 1, 1, minutesOfDay ~/ 60, minutesOfDay % 60);
  return DateFormat.jm().format(time);
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
}

extension on String {
  // Unicode-safe first "character" without pulling in package:characters.
  Iterable<String> get characters => runes.map(String.fromCharCode);
}

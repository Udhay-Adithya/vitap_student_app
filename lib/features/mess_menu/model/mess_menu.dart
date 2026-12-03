// Ported from vitap-mate (MIT License, https://github.com/itsAster0/vitap-mate).

/// A meal slot in the daily mess schedule.
enum Meal {
  breakfast('Breakfast'),
  lunch('Lunch'),
  snacks('Snacks'),
  dinner('Dinner');

  const Meal(this.label);

  final String label;
}

/// A resolved dish entry for a meal.
class MessItem {
  const MessItem(this.name, {this.nonVeg = false});

  final String name;
  final bool nonVeg;

  @override
  bool operator ==(Object other) =>
      other is MessItem && other.name == name && other.nonVeg == nonVeg;

  @override
  int get hashCode => Object.hash(name, nonVeg);

  @override
  String toString() => nonVeg ? '$name [non-veg]' : name;
}

/// A meal's serving window in minutes since midnight.
class MealWindow {
  const MealWindow({required this.start, required this.end});

  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is MealWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'MealWindow($start-$end)';
}

/// One decoded spreadsheet worksheet, in workbook order.
class MessTable {
  const MessTable({required this.name, required this.rows});

  final String name;
  final List<List<String>> rows;
}

/// One day of a parsed mess menu sheet, with its shared block dates and raw meal cells.
class MessDay {
  const MessDay({required this.day, required this.block, required this.meals});

  final int day;
  final List<int> block;
  final Map<Meal, List<String>> meals;
}

/// One parsed mess menu worksheet (for example, "Veg & Non-Veg" or "Special").
class MessSheet {
  const MessSheet({
    required this.name,
    required this.month,
    required this.days,
    required this.instructions,
  });

  final String name;

  /// 1–12 when the sheet title names a month ("... FOR THE MONTH OF NOVEMBER").
  final int? month;

  /// Days present in this sheet, sorted ascending by day of month.
  final List<MessDay> days;
  final List<String> instructions;

  /// Whether the sheet has an entry for [day] of the month.
  bool hasDay(int day) => dayEntry(day) != null;

  /// Returns the [MessDay] entry for [day], or null when absent.
  MessDay? dayEntry(int day) {
    for (final entry in days) {
      if (entry.day == day) return entry;
    }
    return null;
  }

  /// Every date sharing [day]'s fortnightly block (e.g. `[1, 15, 29]`).
  List<int> blockOf(int day) => dayEntry(day)?.block ?? const <int>[];

  /// Resolved dishes for [meal] on [day] of the month.
  List<MessItem> itemsFor(int day, Meal meal) {
    final entry = dayEntry(day);
    if (entry == null) return const <MessItem>[];
    final rawItems = entry.meals[meal] ?? const <String>[];
    final resolved = <MessItem>[];
    for (final raw in rawItems) {
      final item = resolveMessItem(raw, day, entry.block);
      if (item != null) resolved.add(item);
    }
    return resolved;
  }
}

/// Parsed monthly mess menu workbook.
class MessMenu {
  const MessMenu({
    required this.sheets,
    required this.month,
    required this.year,
  });

  final List<MessSheet> sheets;

  /// 1–12 when any parsed sheet names a month.
  final int? month;

  /// Calendar year the dates fall in, or null when parsed without a year.
  final int? year;
}

/// Lifecycle phase of a mess menu relative to today's date.
enum MessPhase { ready, endsSoon, ended, notStarted }

/// Evaluated status of a mess menu on a given day.
class MessMenuStatus {
  const MessMenuStatus({
    required this.phase,
    this.daysLeft,
    this.lastDate,
    this.startsOn,
    this.menuMonth,
  });

  final MessPhase phase;
  final int? daysLeft;
  final DateTime? lastDate;
  final DateTime? startsOn;
  final int? menuMonth;
}

/// Thrown when an uploaded file is not a valid `.xlsx` mess menu.
class MessMenuFormatException implements Exception {
  const MessMenuFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Thrown when an uploaded `.xlsx` menu is for a month that has already ended.
class MessMenuExpiredException extends MessMenuFormatException {
  const MessMenuExpiredException({required this.month, required this.year})
    : super('This mess menu is for a past month.');

  final int month;
  final int year;
}

final RegExp _spaces = RegExp(r'\s+');
final RegExp _nonVegTag = RegExp(
  r'\(\s*(?:non[\s-]*veg|nv)\s*\)',
  caseSensitive: false,
);
final RegExp _vegTag = RegExp(r'\(\s*veg\s*\)', caseSensitive: false);
final RegExp _datesInParens = RegExp(r'\(\s*(\d{1,2}(?:\s*,\s*\d{1,2})*)\s*\)');
final RegExp _number = RegExp(r'\d+');
final RegExp _variantPrefix = RegExp(
  r'^[\s,&/]*(and\s+)?',
  caseSensitive: false,
);

/// Resolves date-specific dish variants and diet tags for [day] within [block].
///
/// For example, `"Aloo Mutter Curry (1), Chickpea Masala (15, 29)"` on day 15
/// returns `MessItem('Chickpea Masala')`, while `"Samosa (2)"` stays intact
/// because `2` is not part of `[1, 15, 29]`.
MessItem? resolveMessItem(String raw, int day, List<int> block) {
  var text = raw.replaceAll(_spaces, ' ').trim();
  final nonVeg = _nonVegTag.hasMatch(text);
  text = text.replaceAll(_nonVegTag, '').replaceAll(_vegTag, '').trim();

  final matches = _datesInParens.allMatches(text).toList();
  final isVariantList =
      matches.isNotEmpty &&
      matches.every(
        (m) => _number
            .allMatches(m.group(1)!)
            .every((d) => block.contains(int.parse(d.group(0)!))),
      );

  if (isVariantList) {
    final picked = <String>[];
    var start = 0;
    for (final match in matches) {
      final dates = _number
          .allMatches(match.group(1)!)
          .map((m) => int.parse(m.group(0)!));
      final label = text
          .substring(start, match.start)
          .replaceFirst(_variantPrefix, '')
          .trim();
      if (dates.contains(day) && label.isNotEmpty) {
        picked.add(label);
      }
      start = match.end;
    }
    if (picked.isEmpty) return null;
    final tail = text.substring(start).trim();
    text = [picked.join(', '), if (tail.isNotEmpty) tail].join(' ');
  }

  text = text.replaceAll(_spaces, ' ').trim();
  if (text.isEmpty) return null;
  return MessItem(text, nonVeg: nonVeg);
}

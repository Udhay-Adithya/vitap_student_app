// Ported from vitap-mate mess_menu.rs (MIT License, https://github.com/itsAster0/vitap-mate).

import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';

const List<String> _months = <String>[
  'january',
  'february',
  'march',
  'april',
  'may',
  'june',
  'july',
  'august',
  'september',
  'october',
  'november',
  'december',
];

const List<String> _weekdays = <String>[
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
  'sun',
];

final RegExp _year20xxPattern = RegExp(r'\b(20\d\d)\b');
final RegExp _instructionNumberPrefix = RegExp(r'^\d+\.\s*');
final RegExp _nonAlnum = RegExp(r'[^a-z0-9]');

/// Reads decoded [tables] as the mess menu for [documentName], inferring its
/// year from [documentName] or the calendar year closest to [now].
MessMenu readMessMenu(
  List<MessTable> tables, {
  required String documentName,
  required DateTime now,
}) {
  final year = messMenuYear(
    detectMessMenuMonth(tables),
    documentName,
    now.year,
    now.month,
  );
  return parseMessMenu(tables, year: year);
}

/// Returns the first month (1–12) named by any mess-menu sheet in [tables].
int? detectMessMenuMonth(List<MessTable> tables) {
  for (final table in tables) {
    final month = _detectSheetMonth(table.rows);
    if (month != null) return month;
  }
  return null;
}

/// Infers the calendar year of a menu whose title names [month] (1–12) and
/// whose file is called [name], relative to [nowYear] and [nowMonth] (1–12).
int messMenuYear(int? month, String name, int nowYear, int nowMonth) {
  final match = _year20xxPattern.firstMatch(name);
  if (match != null) {
    return int.parse(match.group(1)!);
  }
  if (month == null) return nowYear;
  if (month - nowMonth > 6) return nowYear - 1;
  if (nowMonth - month > 6) return nowYear + 1;
  return nowYear;
}

/// Parses decoded [tables] in workbook order; sheets that do not look like a
/// mess menu are skipped.
///
/// When [year] is provided (and a sheet names its month), listed dates falling
/// on another weekday than their block's weekday are dropped, and unlisted
/// dates take the block two weeks before or after on the same weekday.
///
/// Throws [MessMenuFormatException] when no sheet parses as a mess menu.
MessMenu parseMessMenu(List<MessTable> tables, {int? year}) {
  final sheets = <MessSheet>[];
  for (final table in tables) {
    final sheet = _parseSheet(table.name, table.rows, year);
    if (sheet != null) sheets.add(sheet);
  }
  if (sheets.isEmpty) {
    throw const MessMenuFormatException(
      "This spreadsheet doesn't look like a mess menu.",
    );
  }
  int? month;
  for (final sheet in sheets) {
    if (sheet.month != null) {
      month = sheet.month;
      break;
    }
  }
  return MessMenu(sheets: sheets, month: month, year: year);
}

/// Picks the saved sheet index by exact match, loose alphanumeric match, or the
/// default non-special (Veg & Non-Veg) sheet.
int pickPreferredSheetIndex(List<MessSheet> sheets, String? savedSheet) {
  if (sheets.isEmpty) return 0;
  if (savedSheet == null) {
    final regularIndex = sheets.indexWhere((s) {
      final lower = s.name.toLowerCase();
      return !lower.contains('special') &&
          (lower.contains('veg') || lower.contains('regular'));
    });
    return regularIndex != -1 ? regularIndex : 0;
  }
  final exact = sheets.indexWhere((s) => s.name == savedSheet);
  if (exact != -1) return exact;

  String squash(String s) => s.toLowerCase().replaceAll(_nonAlnum, '');
  final wanted = squash(savedSheet);
  if (wanted.isEmpty) return 0;

  final loose = sheets.indexWhere((s) {
    final normalized = squash(s.name);
    return normalized.isNotEmpty &&
        (normalized.contains(wanted) || wanted.contains(normalized));
  });
  return loose != -1 ? loose : 0;
}

int? _detectSheetMonth(List<List<String>> rows) {
  int? month;
  for (final row in rows) {
    for (final cell in row) {
      final lower = cell.toLowerCase();
      if (month == null && lower.contains('menu')) {
        for (var m = 0; m < _months.length; m++) {
          if (lower.contains(_months[m])) {
            month = m + 1;
          }
        }
      }
    }
    if (_findMealColumns(row).length >= 3) {
      return month;
    }
  }
  return null;
}

Map<int, Meal> _findMealColumns(List<String> row) {
  final found = <int, Meal>{};
  for (var col = 0; col < row.length; col++) {
    final lower = row[col].trim().toLowerCase();
    for (final meal in Meal.values) {
      if (lower == meal.name || lower == meal.label.toLowerCase()) {
        found[col] = meal;
      }
    }
  }
  return found;
}

class _Block {
  _Block(this.weekday, this.dates);

  final int weekday;
  final List<int> dates;
  final Map<Meal, List<String>> meals = <Meal, List<String>>{};
}

MessSheet? _parseSheet(String name, List<List<String>> rows, int? year) {
  int? month;
  int? headerRow;
  final mealColumns = <int, Meal>{};

  for (var r = 0; r < rows.length && headerRow == null; r++) {
    final row = rows[r];
    for (final cell in row) {
      final lower = cell.toLowerCase();
      if (month == null && lower.contains('menu')) {
        for (var m = 0; m < _months.length; m++) {
          if (lower.contains(_months[m])) {
            month = m + 1;
          }
        }
      }
    }
    final found = _findMealColumns(row);
    if (found.length >= 3) {
      headerRow = r;
      mealColumns.addAll(found);
    }
  }

  if (headerRow == null) return null;

  final blocks = <_Block>[];
  final instructions = <String>[];
  var inInstructions = false;

  for (var r = headerRow + 1; r < rows.length; r++) {
    final row = rows[r];
    if (row.join(' ').toLowerCase().contains('instruction')) {
      inInstructions = true;
      continue;
    }
    if (inInstructions) {
      for (final cell in row) {
        for (final line in cell.split('\n')) {
          final cleaned = line
              .trim()
              .replaceFirst(_instructionNumberPrefix, '')
              .trim();
          if (cleaned.isNotEmpty) {
            instructions.add(cleaned);
          }
        }
      }
      continue;
    }

    for (final cell in row) {
      final parsed = _parseDayCell(cell.trim());
      if (parsed != null) {
        blocks.add(_Block(parsed.$1, parsed.$2));
        break;
      }
    }

    if (blocks.isEmpty) continue;
    final current = blocks.last;
    mealColumns.forEach((column, meal) {
      if (column >= row.length) return;
      final text = row[column].trim();
      if (text.isEmpty) return;
      (current.meals[meal] ??= <String>[]).add(text);
    });
  }

  if (year != null && month != null) {
    _assignDates(blocks, year, month);
  }

  final byDay = <int, MessDay>{};
  for (final block in blocks) {
    for (final day in block.dates) {
      byDay.putIfAbsent(
        day,
        () => MessDay(
          day: day,
          block: List<int>.unmodifiable(block.dates),
          meals: <Meal, List<String>>{
            for (final entry in block.meals.entries)
              entry.key: List<String>.unmodifiable(entry.value),
          },
        ),
      );
    }
  }

  if (byDay.isEmpty) return null;

  final sortedDays = byDay.keys.toList()..sort();
  return MessSheet(
    name: name.trim(),
    month: month,
    days: List<MessDay>.unmodifiable([for (final d in sortedDays) byDay[d]!]),
    instructions: List<String>.unmodifiable(instructions),
  );
}

/// Validates listed dates against their block weekday and fills missing dates
/// from the matching fortnightly block (+14 / -14 days).
void _assignDates(List<_Block> blocks, int year, int month) {
  if (month < 1 || month > 12) return;
  final length = DateTime.utc(year, month + 1, 0).day;
  int weekdayOf(int day) => DateTime.utc(year, month, day).weekday;

  for (final block in blocks) {
    block.dates.retainWhere(
      (d) => d >= 1 && d <= length && weekdayOf(d) == block.weekday,
    );
  }

  for (var day = 1; day <= length; day++) {
    final alreadyAssigned = blocks.any((b) => b.dates.contains(day));
    if (alreadyAssigned) continue;

    final targetWeekday = weekdayOf(day);
    for (final block in blocks) {
      if (block.weekday == targetWeekday &&
          (block.dates.contains(day - 14) || block.dates.contains(day + 14))) {
        block.dates.add(day);
        block.dates.sort();
        break;
      }
    }
  }
}

/// Parses `"Thu\n1, 15, 29"` or `"Wed / 11, 26"` without regex backtracking.
(int weekday, List<int> dates)? _parseDayCell(String trimmed) {
  final lower = trimmed.toLowerCase();
  int? weekday;
  var index = 0;

  for (var i = 0; i < _weekdays.length; i++) {
    if (lower.startsWith(_weekdays[i])) {
      weekday = i + 1;
      index = _weekdays[i].length;
      break;
    }
  }
  if (weekday == null) return null;

  while (index < lower.length && _isAsciiLower(lower.codeUnitAt(index))) {
    index++;
  }
  if (index < lower.length && lower[index] == '.') {
    index++;
  }
  while (index < lower.length && _isDayHeaderSep(lower.codeUnitAt(index))) {
    index++;
  }
  if (index >= lower.length) return null;

  final dates = <int>[];
  var matchedAny = false;
  while (index < lower.length) {
    final numStart = index;
    while (index < lower.length &&
        index - numStart < 2 &&
        _isAsciiDigit(lower.codeUnitAt(index))) {
      index++;
    }
    if (index == numStart) return null;
    matchedAny = true;
    final value = int.parse(lower.substring(numStart, index));
    if (value >= 1 && value <= 31 && !dates.contains(value)) {
      dates.add(value);
    }
    while (index < lower.length && _isDateListSep(lower.codeUnitAt(index))) {
      index++;
    }
  }
  return matchedAny ? (weekday, dates) : null;
}

bool _isAsciiLower(int code) => code >= 97 && code <= 122;

bool _isAsciiDigit(int code) => code >= 48 && code <= 57;

bool _isWhitespace(int code) =>
    code == 0x20 || code == 0x09 || code == 0x0A || code == 0x0D;

bool _isDayHeaderSep(int code) =>
    _isWhitespace(code) ||
    code == 0x2C || // ,
    code == 0x3A || // :
    code == 0x2F || // /
    code == 0x2D; // -

bool _isDateListSep(int code) =>
    _isWhitespace(code) ||
    code == 0x2C || // ,
    code == 0x26 || // &
    code == 0x61 || // a
    code == 0x6E || // n
    code == 0x64; // d

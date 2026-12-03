// Ported from vitap-mate mess_menu.rs & today.rs (MIT License, https://github.com/itsAster0/vitap-mate).

import 'package:intl/intl.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';

/// Default VIT-AP mess serving windows, in minutes since midnight.
const Map<Meal, MealWindow> defaultMealWindows = <Meal, MealWindow>{
  Meal.breakfast: MealWindow(start: 7 * 60 + 15, end: 9 * 60),
  Meal.lunch: MealWindow(start: 12 * 60 + 30, end: 14 * 60),
  Meal.snacks: MealWindow(start: 16 * 60 + 30, end: 18 * 60 + 15),
  Meal.dinner: MealWindow(start: 19 * 60 + 15, end: 21 * 60),
};

/// Encodes [windows] as `"435-540,750-840,990-1095,1155-1260"`, Breakfast to Dinner.
String encodeMealWindows(Map<Meal, MealWindow> windows) => [
  for (final meal in Meal.values)
    '${(windows[meal] ?? defaultMealWindows[meal]!).start}-'
        '${(windows[meal] ?? defaultMealWindows[meal]!).end}',
].join(',');

/// Decodes an encoded meal-windows string, falling back per meal on missing or
/// malformed values.
Map<Meal, MealWindow> decodeMealWindows(String? raw) {
  final parts = raw?.split(',') ?? const <String>[];
  return <Meal, MealWindow>{
    for (final meal in Meal.values) meal: _parseWindow(parts, meal),
  };
}

MealWindow _parseWindow(List<String> parts, Meal meal) {
  final fallback = defaultMealWindows[meal]!;
  if (meal.index >= parts.length) return fallback;
  final pieces = parts[meal.index].split('-');
  if (pieces.length != 2) return fallback;
  final start = int.tryParse(pieces[0]);
  final end = int.tryParse(pieces[1]);
  if (start == null || end == null || end <= start) return fallback;
  return MealWindow(start: start, end: end);
}

/// Formats a [MealWindow] like `"7:15–9:00 AM"` or `"11:30 AM–1:00 PM"`.
String formatMealWindow(MealWindow window) {
  String formatClock(int minutes, String pattern) => DateFormat(
    pattern,
  ).format(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

  final samePeriod = (window.start < 12 * 60) == (window.end < 12 * 60);
  return '${formatClock(window.start, samePeriod ? 'h:mm' : 'h:mm a')}–'
      '${formatClock(window.end, 'h:mm a')}';
}

/// Returns the meal currently being served at [minuteOfDay], or the next meal;
/// returns null after dinner ends.
Meal? currentOrNextMeal(
  int minuteOfDay, [
  Map<Meal, MealWindow> windows = defaultMealWindows,
]) {
  for (final meal in Meal.values) {
    final window = windows[meal] ?? defaultMealWindows[meal]!;
    if (minuteOfDay < window.end) return meal;
  }
  return null;
}

/// Status of a meal card for a given [date] relative to [now].
enum MealStatus { normal, past, now, next }

/// Determines whether [meal] on [date] is live, upcoming, past, or normal.
MealStatus mealStatusFor({
  required Meal meal,
  required DateTime date,
  required DateTime now,
  Map<Meal, MealWindow> windows = defaultMealWindows,
}) {
  final selectedDay = DateTime(date.year, date.month, date.day);
  final today = DateTime(now.year, now.month, now.day);

  if (selectedDay.isBefore(today)) return MealStatus.past;
  if (selectedDay.isAfter(today)) return MealStatus.normal;

  final minute = now.hour * 60 + now.minute;
  final activeOrNext = currentOrNextMeal(minute, windows);
  if (activeOrNext == null) return MealStatus.past;
  if (meal.index < activeOrNext.index) return MealStatus.past;
  if (meal == activeOrNext) {
    final window = windows[meal] ?? defaultMealWindows[meal]!;
    return minute >= window.start ? MealStatus.now : MealStatus.next;
  }
  return MealStatus.normal;
}

/// Evaluates where [sheet] of [menu] stands relative to [now].
MessMenuStatus evaluateMessStatus({
  required MessMenu menu,
  required MessSheet sheet,
  required DateTime now,
}) {
  final year = menu.year;
  final month = menu.month;
  if (year == null || month == null || sheet.days.isEmpty) {
    return const MessMenuStatus(phase: MessPhase.ready);
  }

  final first = DateTime(year, month, sheet.days.first.day);
  final last = DateTime(year, month, sheet.days.last.day);
  final today = DateTime(now.year, now.month, now.day);

  if (today.isBefore(first)) {
    return MessMenuStatus(
      phase: MessPhase.notStarted,
      startsOn: first,
      menuMonth: month,
    );
  }
  if (today.isAfter(last)) {
    return MessMenuStatus(
      phase: MessPhase.ended,
      lastDate: last,
      menuMonth: month,
    );
  }
  final daysLeft = last.difference(today).inDays;
  if (daysLeft <= 3) {
    return MessMenuStatus(
      phase: MessPhase.endsSoon,
      daysLeft: daysLeft,
      lastDate: last,
      menuMonth: month,
    );
  }
  return MessMenuStatus(
    phase: MessPhase.ready,
    lastDate: last,
    menuMonth: month,
  );
}

/// Returns `true` once [menu]'s month has completely passed as of [now].
///
/// Undated menus (`month == null` or `year == null`) never auto-expire.
bool isMenuExpired(MessMenu menu, DateTime now) {
  final year = menu.year;
  final month = menu.month;
  if (year == null || month == null) return false;

  final today = DateTime(now.year, now.month, now.day);
  int? maxLastDay;
  for (final sheet in menu.sheets) {
    if (sheet.days.isEmpty) continue;
    final last = sheet.days.last.day;
    if (maxLastDay == null || last > maxLastDay) {
      maxLastDay = last;
    }
  }
  if (maxLastDay != null) {
    final lastDate = DateTime(year, month, maxLastDay);
    return today.isAfter(lastDate);
  }
  return now.year > year || (now.year == year && now.month > month);
}

/// The seven dates shown on the timetable tabs, Sunday first, at midnight.
///
/// [weekOffset] counts weeks from the one containing [now]; -1 is last week.
List<DateTime> timetableWeekDates(DateTime now, {int weekOffset = 0}) {
  // weekday is 1 (Monday) to 7 (Sunday); Sunday is the first tab.
  final int sunday = now.day - now.weekday % 7 + weekOffset * 7;
  // The DateTime constructor rolls over months and years by calendar day.
  return List<DateTime>.generate(
    7,
    (int i) => DateTime(now.year, now.month, sunday + i),
  );
}

bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "Next week ×2", "Last week ×1", or null for the current week.
String? weekOffsetLabel(int weekOffset) {
  if (weekOffset == 0) return null;
  final String direction = weekOffset > 0 ? 'Next week' : 'Last week';
  return '$direction ×${weekOffset.abs()}';
}

/// Which calendar date each timetable tab stands for.
///
/// The tabs run Sunday to Saturday, so "this week" here is the Sunday on or
/// before [now] and the six days after it. That is not the Monday-first week
/// the academic calendar uses, and it does not need to be: it only has to
/// match the order of the tabs.
library;

/// The seven dates of a week, Sunday first, at midnight.
///
/// [weekOffset] picks the week relative to the one containing [now]: 0 is
/// this week, -1 last week, 1 next week.
///
/// Built with the `DateTime` constructor rather than by adding `Duration`s, so
/// that month and year boundaries roll over by calendar day instead of by
/// 24-hour steps.
List<DateTime> timetableWeekDates(DateTime now, {int weekOffset = 0}) {
  // DateTime.weekday is 1 (Monday) to 7 (Sunday); Sunday is the 0th tab.
  final int sunday = now.day - now.weekday % 7 + weekOffset * 7;
  return List<DateTime>.generate(
    7,
    (int i) => DateTime(now.year, now.month, sunday + i),
  );
}

/// Whether [a] and [b] fall on the same calendar day, ignoring the time.
bool isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Where the shown week sits relative to this one, for the header: nothing on
/// the current week, otherwise "Next week ×1", "Next week ×2", "Last week ×1"
/// and so on. The tabs already carry the dates; what is easy to lose after a
/// few taps of the arrows is that you are no longer looking at this week.
String? weekOffsetLabel(int weekOffset) {
  if (weekOffset == 0) return null;
  final String direction = weekOffset > 0 ? 'Next week' : 'Last week';
  return '$direction ×${weekOffset.abs()}';
}

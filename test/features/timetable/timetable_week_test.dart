import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/timetable/utils/timetable_week.dart';

List<int> days(List<DateTime> dates) => [for (final d in dates) d.day];

void main() {
  test('starts on the Sunday before a midweek day', () {
    // Wednesday 10 December 2025.
    final week = timetableWeekDates(DateTime(2025, 12, 10, 14, 30));

    expect(days(week), [7, 8, 9, 10, 11, 12, 13]);
    expect(week.first.weekday, DateTime.sunday);
    expect(week.last.weekday, DateTime.saturday);
  });

  test('a Sunday is the first tab of its own week, not the last', () {
    // DateTime.weekday calls Sunday 7; the tabs call it 0.
    final week = timetableWeekDates(DateTime(2025, 12, 7));

    expect(week.first, DateTime(2025, 12, 7));
  });

  test('a Saturday is the last tab of its week', () {
    final week = timetableWeekDates(DateTime(2025, 12, 13, 23, 59));

    expect(week.last, DateTime(2025, 12, 13));
    expect(week.first, DateTime(2025, 12, 7));
  });

  test('rolls over month and year boundaries', () {
    // Thursday 1 January 2026; its Sunday is in December 2025.
    final week = timetableWeekDates(DateTime(2026, 1, 1));

    expect(week.first, DateTime(2025, 12, 28));
    expect(days(week), [28, 29, 30, 31, 1, 2, 3]);
  });

  test('dates are at midnight, whatever time it is now', () {
    final week = timetableWeekDates(DateTime(2025, 12, 10, 18, 45, 12));

    for (final date in week) {
      expect(date, DateTime(date.year, date.month, date.day));
    }
  });

  group('weekOffset', () {
    test('steps whole weeks either way from the current one', () {
      final now = DateTime(2025, 12, 10);

      expect(
        timetableWeekDates(now, weekOffset: 1).first,
        DateTime(2025, 12, 14),
      );
      expect(
        timetableWeekDates(now, weekOffset: -1).first,
        DateTime(2025, 11, 30),
      );
    });

    test('next week from late December lands in January', () {
      final week = timetableWeekDates(DateTime(2025, 12, 31), weekOffset: 1);

      expect(week.first, DateTime(2026, 1, 4));
      expect(week.last, DateTime(2026, 1, 10));
    });

    test('every offset week still runs Sunday to Saturday', () {
      for (final offset in [-3, -1, 0, 2, 5]) {
        final week = timetableWeekDates(
          DateTime(2026, 3, 18),
          weekOffset: offset,
        );
        expect(week.first.weekday, DateTime.sunday, reason: 'offset $offset');
        expect(week.last.weekday, DateTime.saturday, reason: 'offset $offset');
      }
    });
  });

  group('isSameDate', () {
    test('ignores the time of day', () {
      expect(
        isSameDate(
          DateTime(2025, 12, 10, 0, 0),
          DateTime(2025, 12, 10, 23, 59),
        ),
        isTrue,
      );
    });

    test('the same day number in another month is a different date', () {
      // Locks down comparing only .day, which would mark today on every
      // week that happens to contain the same day number.
      expect(
        isSameDate(DateTime(2025, 12, 10), DateTime(2025, 11, 10)),
        isFalse,
      );
      expect(
        isSameDate(DateTime(2025, 12, 10), DateTime(2024, 12, 10)),
        isFalse,
      );
    });
  });

  group('weekOffsetLabel', () {
    test('says nothing on the current week', () {
      expect(weekOffsetLabel(0), isNull);
    });

    test('counts weeks ahead with a multiplier', () {
      expect(weekOffsetLabel(1), 'Next week ×1');
      expect(weekOffsetLabel(3), 'Next week ×3');
    });

    test('counts weeks back the same way', () {
      expect(weekOffsetLabel(-1), 'Last week ×1');
      expect(weekOffsetLabel(-2), 'Last week ×2');
    });
  });
}

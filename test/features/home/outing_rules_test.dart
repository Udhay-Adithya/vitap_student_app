import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/utils/outing_rules.dart';

/// 2026-08-09 is a Sunday, so 08-10 is the Monday after it and 08-07/08-08 are
/// the Friday and Saturday that carry their deadlines.
final DateTime sunday = DateTime(2026, 8, 9);
final DateTime monday = DateTime(2026, 8, 10);

void main() {
  group('isOutingTimeAllowed', () {
    test('accepts the window and its boundaries', () {
      expect(isOutingTimeAllowed(const TimeOfDay(hour: 6, minute: 0)), isTrue);
      expect(
        isOutingTimeAllowed(const TimeOfDay(hour: 13, minute: 30)),
        isTrue,
      );
      expect(isOutingTimeAllowed(const TimeOfDay(hour: 22, minute: 0)), isTrue);
    });

    test('rejects outside the window', () {
      expect(
        isOutingTimeAllowed(const TimeOfDay(hour: 5, minute: 59)),
        isFalse,
      );
      expect(
        isOutingTimeAllowed(const TimeOfDay(hour: 22, minute: 1)),
        isFalse,
      );
      expect(isOutingTimeAllowed(const TimeOfDay(hour: 0, minute: 0)), isFalse);
    });
  });

  group('weekendOutingDeadline', () {
    test('closes two days before, at the end of that day', () {
      expect(weekendOutingDeadline(sunday), DateTime(2026, 8, 7, 23, 59, 59));
      expect(weekendOutingDeadline(monday), DateTime(2026, 8, 8, 23, 59, 59));
    });

    test('is null for a day that is not an outing day', () {
      expect(weekendOutingDeadline(DateTime(2026, 8, 11)), isNull);
    });
  });

  group('isWeekendOutingOpen', () {
    test('is open right up to the deadline', () {
      expect(
        isWeekendOutingOpen(sunday, now: DateTime(2026, 8, 7, 23, 59, 59)),
        isTrue,
      );
      expect(isWeekendOutingOpen(sunday, now: DateTime(2026, 8, 5, 9)), isTrue);
    });

    test('is closed once the deadline passes', () {
      expect(
        isWeekendOutingOpen(sunday, now: DateTime(2026, 8, 8, 0, 0, 1)),
        isFalse,
      );
    });

    // Regression: the old rule compared against a computed "upcoming" day and
    // returned "not passed" for anything that did not match it, so applying for
    // today's Monday outing bypassed the Saturday deadline entirely.
    test('is closed for an outing today, on the day itself', () {
      expect(isWeekendOutingOpen(monday, now: monday), isFalse);
      expect(isWeekendOutingOpen(sunday, now: sunday), isFalse);
    });

    test('is closed for a day that is not an outing day', () {
      expect(
        isWeekendOutingOpen(DateTime(2026, 8, 11), now: DateTime(2026, 8, 5)),
        isFalse,
      );
    });
  });

  group('isSelectableWeekendOutingDate', () {
    test('offers only Sundays and Mondays that are still open', () {
      final DateTime now = DateTime(2026, 8, 5, 12);
      expect(isSelectableWeekendOutingDate(sunday, now: now), isTrue);
      expect(isSelectableWeekendOutingDate(monday, now: now), isTrue);
      expect(
        isSelectableWeekendOutingDate(DateTime(2026, 8, 11), now: now),
        isFalse,
      );
    });

    test('bypass lifts the deadline but not the weekday rule', () {
      expect(
        isSelectableWeekendOutingDate(monday, now: monday, bypass: true),
        isTrue,
      );
      expect(
        isSelectableWeekendOutingDate(
          DateTime(2026, 8, 11),
          now: monday,
          bypass: true,
        ),
        isFalse,
      );
    });
  });

  group('isWeekendOutingFormOpen', () {
    // VTOP only renders the form Tue 00:00 → Sat 23:59; outside that it returns
    // the page without the student fields at all.
    test('is open Tuesday through Saturday', () {
      expect(isWeekendOutingFormOpen(now: DateTime(2026, 8, 4)), isTrue);
      expect(isWeekendOutingFormOpen(now: DateTime(2026, 8, 5)), isTrue);
      expect(isWeekendOutingFormOpen(now: DateTime(2026, 8, 6)), isTrue);
      expect(isWeekendOutingFormOpen(now: DateTime(2026, 8, 7)), isTrue);
      expect(
        isWeekendOutingFormOpen(now: DateTime(2026, 8, 8, 23, 59)),
        isTrue,
      );
    });

    test('is closed on Sunday and Monday', () {
      expect(isWeekendOutingFormOpen(now: sunday), isFalse);
      expect(isWeekendOutingFormOpen(now: monday), isFalse);
    });

    // Saturday has to be open or a Monday outing could never be applied for on
    // its own deadline day.
    test('covers the Saturday deadline for a Monday outing', () {
      final DateTime saturday = DateTime(2026, 8, 8, 20);
      expect(isWeekendOutingFormOpen(now: saturday), isTrue);
      expect(isWeekendOutingOpen(monday, now: saturday), isTrue);
    });
  });

  group('nextWeekendOutingFormOpening', () {
    test('points at the coming Tuesday', () {
      expect(
        nextWeekendOutingFormOpening(now: DateTime(2026, 8, 8, 14)),
        DateTime(2026, 8, 11),
      );
      expect(nextWeekendOutingFormOpening(now: monday), DateTime(2026, 8, 11));
    });

    test('skips to next week when already Tuesday', () {
      expect(
        nextWeekendOutingFormOpening(now: DateTime(2026, 8, 4, 9)),
        DateTime(2026, 8, 11),
      );
    });
  });

  group('validateOutingSpan', () {
    final DateTime aWeekBefore = sunday.subtract(const Duration(days: 7));

    test('accepts a return after the departure', () {
      expect(
        validateOutingSpan(
          fromDate: sunday,
          fromTime: '09:00',
          toDate: sunday,
          toTime: '18:00',
          now: aWeekBefore,
          kind: LeaveKind.vacation,
        ),
        isNull,
      );
      expect(
        validateOutingSpan(
          fromDate: sunday,
          fromTime: '20:00',
          toDate: monday,
          toTime: '08:00',
          now: aWeekBefore,
          kind: LeaveKind.vacation,
        ),
        isNull,
      );
    });

    // VTOP's page let a same-day general outing through, then refused it on
    // submit with "Minimum 1 day (24 hours) leave required.". Seen live in
    // December 2026: 23 hours refused, exactly 24 accepted.
    test('holds a general outing to at least 24 hours', () {
      String? general(String toTime, {DateTime? toDate}) => validateOutingSpan(
        fromDate: sunday,
        fromTime: '10:00',
        toDate: toDate ?? monday,
        toTime: toTime,
        now: aWeekBefore,
      );

      expect(general('18:00', toDate: sunday), isNotNull);
      expect(general('09:00'), isNotNull);
      expect(general('10:00'), isNull);
    });

    test('lets a vacation end the day it starts', () {
      expect(
        validateOutingSpan(
          fromDate: sunday,
          fromTime: '10:00',
          toDate: sunday,
          toTime: '18:00',
          now: aWeekBefore,
          kind: LeaveKind.vacation,
        ),
        isNull,
      );
    });

    test('offers a general return no earlier than the next day', () {
      expect(
        firstReturnDate(LeaveKind.general, DateTime(2026, 12, 15, 10)),
        DateTime(2026, 12, 16),
      );
      expect(
        firstReturnDate(LeaveKind.vacation, DateTime(2026, 12, 15, 10)),
        DateTime(2026, 12, 15),
      );
    });

    // Regression: nothing related the two halves, so this submitted happily and
    // was only rejected by VTOP a round trip later.
    test('rejects a return before the departure', () {
      expect(
        validateOutingSpan(
          fromDate: monday,
          fromTime: '09:00',
          toDate: sunday,
          toTime: '18:00',
          now: aWeekBefore,
        ),
        isNotNull,
      );
    });

    test('rejects a return at the same moment as the departure', () {
      expect(
        validateOutingSpan(
          fromDate: sunday,
          fromTime: '09:00',
          toDate: sunday,
          toTime: '09:00',
          now: aWeekBefore,
        ),
        isNotNull,
      );
    });

    test('stays quiet while the form is still incomplete', () {
      expect(
        validateOutingSpan(
          fromDate: sunday,
          fromTime: null,
          toDate: null,
          toTime: null,
        ),
        isNull,
      );
    });

    // VTOP's general outing page refuses a departure less than a day away.
    test('rejects a general outing that starts within 24 hours', () {
      final DateTime now = DateTime(2026, 12, 7, 10);
      expect(
        validateOutingSpan(
          fromDate: DateTime(2026, 12, 8),
          fromTime: '09:00',
          toDate: DateTime(2026, 12, 8),
          toTime: '18:00',
          now: now,
        ),
        isNotNull,
      );
      expect(
        validateOutingSpan(
          fromDate: DateTime(2026, 12, 8),
          fromTime: '10:00',
          toDate: DateTime(2026, 12, 9),
          toTime: '18:00',
          now: now,
        ),
        isNull,
      );
    });

    test('lets a vacation start sooner than 24 hours', () {
      expect(
        validateOutingSpan(
          fromDate: DateTime(2026, 12, 7),
          fromTime: '18:00',
          toDate: DateTime(2026, 12, 10),
          toTime: '18:00',
          now: DateTime(2026, 12, 7, 10),
          kind: LeaveKind.vacation,
        ),
        isNull,
      );
    });

    // VTOP's date picker stops the return 15 days after the departure date.
    test('holds a general outing to a return within 15 days', () {
      final DateTime from = DateTime(2026, 12, 10);
      String? span(int days) => validateOutingSpan(
        fromDate: from,
        fromTime: '09:00',
        toDate: from.add(Duration(days: days)),
        toTime: '18:00',
        now: DateTime(2026, 12, 1),
      );
      expect(span(15), isNull);
      expect(span(16), isNotNull);
    });

    // VTOP counts a vacation's days inclusively against its maxAllowed.
    test('holds a vacation to 21 days counting both ends', () {
      final DateTime from = DateTime(2026, 12, 20);
      String? span(int extraDays) => validateOutingSpan(
        fromDate: from,
        fromTime: '09:00',
        toDate: from.add(Duration(days: extraDays)),
        toTime: '18:00',
        now: DateTime(2026, 12, 1),
        kind: LeaveKind.vacation,
      );
      expect(span(20), isNull, reason: '20 Dec to 9 Jan is 21 days');
      expect(span(21), isNotNull, reason: '20 Dec to 10 Jan is 22 days');
    });
  });

  group('lastReturnDate', () {
    test('ends a general outing 15 days after departure', () {
      expect(
        lastReturnDate(LeaveKind.general, DateTime(2026, 12, 10, 14, 30)),
        DateTime(2026, 12, 25),
      );
    });

    test('ends a vacation on its 21st day', () {
      expect(
        lastReturnDate(LeaveKind.vacation, DateTime(2026, 12, 20)),
        DateTime(2027, 1, 9),
      );
    });
  });

  // VTOP's return hour list stops at 20:00 while departures run to 22:00.
  group('return window', () {
    test('allows a return up to 20:00 only', () {
      const TimeOfDay latest = outingReturnWindowEnd;
      expect(
        isOutingTimeAllowed(
          const TimeOfDay(hour: 20, minute: 0),
          latest: latest,
        ),
        isTrue,
      );
      expect(
        isOutingTimeAllowed(
          const TimeOfDay(hour: 20, minute: 1),
          latest: latest,
        ),
        isFalse,
      );
      expect(
        isOutingTimeAllowed(
          const TimeOfDay(hour: 21, minute: 0),
          latest: latest,
        ),
        isFalse,
      );
    });
  });

  group('leaveRules', () {
    // The note under the form repeats VTOP's own limits; a number typed into
    // the text by hand would drift from the one the pickers enforce.
    test('states the general outing limits the form enforces', () {
      final String rules = leaveRules(LeaveKind.general).join(' ');
      expect(rules, contains('24 hours'));
      expect(rules, contains('$generalOutingMaxDaysAhead days ahead'));
      expect(rules, contains('within $generalOutingMaxSpanDays days'));
    });

    test('states the vacation limit, counting both ends', () {
      expect(
        leaveRules(LeaveKind.vacation).first,
        startsWith('Up to $vacationMaxDays days'),
      );
      expect(leaveRules(LeaveKind.vacation).join(' '), isNot(contains('24')));
    });

    test('states the general outing minimum length', () {
      expect(
        leaveRules(LeaveKind.general).join(' '),
        contains('Stay out at least 24 hours'),
      );
    });

    // The note used to say any pending request blocks the next one. Seen live,
    // a vacation was accepted while a general outing still waited for the
    // mentor, so the line belongs to general outings only.
    test('says only a general outing waits on the pending request', () {
      expect(
        leaveRules(LeaveKind.general).join(' '),
        contains('still waits for your mentor'),
      );
      expect(
        leaveRules(LeaveKind.vacation).join(' '),
        isNot(contains('mentor')),
      );
    });

    test('gives the departure and return windows', () {
      for (final LeaveKind kind in LeaveKind.values) {
        expect(
          leaveRules(kind),
          contains(
            'Leave between 6:00 AM and 10:00 PM, and return between '
            '6:00 AM and 8:00 PM.',
          ),
        );
      }
    });
  });
}

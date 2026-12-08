/// The hostel's rules for when you may leave and when you must be back.
///
/// Pulled out of the form widgets so they can be read, reused and tested. The
/// deadline rule in particular used to live inside a `StatefulWidget` and could
/// only be exercised by driving the UI — which is how it kept a hole in it.
library;

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:vit_ap_student_app/core/utils/format_to_12_hour.dart';
import 'package:vit_ap_student_app/core/utils/parse_class_time.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';

/// Earliest a general outing or vacation may start or end.
const TimeOfDay outingWindowStart = TimeOfDay(hour: 6, minute: 0);

/// Latest departure. VTOP's hour list runs to 22, and 22 offers only `:00`.
const TimeOfDay outingWindowEnd = TimeOfDay(hour: 22, minute: 0);

/// Latest return. VTOP's return hour list stops at 20, two hours before the
/// departure list does, and 20 offers only `:00`.
const TimeOfDay outingReturnWindowEnd = TimeOfDay(hour: 20, minute: 0);

/// Whether a general outing or vacation may start or end at [time], with
/// [latest] as the end of the window.
///
/// Purely a decision: the old version also raised a snackbar from inside what
/// callers passed as a validator, which is why it could not be reused.
bool isOutingTimeAllowed(TimeOfDay time, {TimeOfDay latest = outingWindowEnd}) {
  final int minutes = time.hour * 60 + time.minute;
  return minutes >= outingWindowStart.hour * 60 + outingWindowStart.minute &&
      minutes <= latest.hour * 60 + latest.minute;
}

/// [time] as the form shows it, `6:00 AM`.
String formatOutingClock(TimeOfDay time) => formatTo12Hour(
  '${time.hour.toString().padLeft(2, '0')}:'
  '${time.minute.toString().padLeft(2, '0')}',
);

/// VTOP's rules for a general outing or a vacation, as the form lists them.
///
/// Every line is one VTOP itself enforces, on its page or when it refuses a
/// request, and each is built from the same constant the form checks against,
/// so the list cannot promise something the pickers do not do.
List<String> leaveRules(LeaveKind kind) => <String>[
  ...switch (kind) {
    LeaveKind.general => <String>[
      'Apply at least 24 hours before you leave, and up to '
          '$generalOutingMaxDaysAhead days ahead.',
      'Stay out at least 24 hours, and return within '
          '$generalOutingMaxSpanDays days of the day you leave.',
    ],
    LeaveKind.vacation => <String>[
      'Up to $vacationMaxDays days, counting the day you leave and the day '
          'you return.',
    ],
  },
  'Leave between ${formatOutingClock(outingWindowStart)} and '
      '${formatOutingClock(outingWindowEnd)}, and return between '
      '${formatOutingClock(outingWindowStart)} and '
      '${formatOutingClock(outingReturnWindowEnd)}.',
  // Seen live: a general outing is refused while a general outing or a
  // vacation waits for the mentor, but a vacation is accepted while a general
  // outing waits.
  if (kind == LeaveKind.general)
    'VTOP turns down a general outing while an earlier general outing or '
        'vacation still waits for your mentor.',
];

/// Weekend outings run on Sundays and Mondays only.
bool isWeekendOutingDay(DateTime date) =>
    date.weekday == DateTime.sunday || date.weekday == DateTime.monday;

/// The moment applications close for an outing on [outingDate] — two days
/// before, at the end of the day. Returns `null` for a date that isn't a
/// weekend outing day at all.
///
/// Derived from the outing date itself rather than from "the upcoming Sunday".
/// The previous version compared against a computed target day and returned
/// "deadline not passed" for anything that didn't match it — so an outing on
/// *today's* Monday skipped the check entirely and stayed applicable long after
/// Saturday night.
DateTime? weekendOutingDeadline(DateTime outingDate) {
  if (!isWeekendOutingDay(outingDate)) return null;
  return DateTime(
    outingDate.year,
    outingDate.month,
    outingDate.day - 2,
    23,
    59,
    59,
  );
}

/// Whether an application for [outingDate] can still be submitted.
///
/// [now] is injectable so the rule can be tested without waiting for a weekend.
bool isWeekendOutingOpen(DateTime outingDate, {DateTime? now}) {
  final DateTime? deadline = weekendOutingDeadline(outingDate);
  if (deadline == null) return false;
  return !(now ?? DateTime.now()).isAfter(deadline);
}

/// Whether the date picker should offer [date] for a weekend outing.
///
/// [bypass] mirrors the developer preference that lifts the restriction.
bool isSelectableWeekendOutingDate(
  DateTime date, {
  DateTime? now,
  bool bypass = false,
}) {
  if (!isWeekendOutingDay(date)) return false;
  return bypass || isWeekendOutingOpen(date, now: now);
}

/// Resolves a picked date plus an `HH:mm` string into one moment.
DateTime? combineDateAndTime(DateTime? date, String? time) {
  if (date == null) return null;
  return parseClassTime(time, onDate: date);
}

/// Checks a general outing's or vacation's departure against its return.
///
/// Returns the problem, or `null` when the pair is fine. Nothing related the two
/// halves before, so a return date earlier than the departure submitted happily
/// and was only rejected by VTOP a round trip later.
///
/// The rest mirrors the checks VTOP makes: a general outing must start at
/// least [generalOutingMinNotice] from [now], last at least
/// [generalOutingMinLength] and end within [generalOutingMaxSpanDays] of its
/// departure date; a vacation may start sooner and end the same day, but last
/// at most [vacationMaxDays], counting both ends.
String? validateOutingSpan({
  required DateTime? fromDate,
  required String? fromTime,
  required DateTime? toDate,
  required String? toTime,
  LeaveKind kind = LeaveKind.general,
  DateTime? now,
}) {
  final DateTime? from = combineDateAndTime(fromDate, fromTime);
  final DateTime? to = combineDateAndTime(toDate, toTime);
  // Individual field validators already report the missing pieces.
  if (from == null || to == null) return null;

  if (!to.isAfter(from)) {
    return 'Return must be after departure';
  }

  final int spanDays = _dateOnly(to).difference(_dateOnly(from)).inDays;
  switch (kind) {
    case LeaveKind.general:
      if (from.difference(now ?? DateTime.now()) < generalOutingMinNotice) {
        return 'A general outing must start at least 24 hours from now';
      }
      if (to.difference(from) < generalOutingMinLength) {
        return 'A general outing must last at least 24 hours';
      }
      if (spanDays > generalOutingMaxSpanDays) {
        return 'Return within $generalOutingMaxSpanDays days of leaving, '
            'or apply for a vacation';
      }
    case LeaveKind.vacation:
      if (spanDays + 1 > vacationMaxDays) {
        return 'A vacation can be at most $vacationMaxDays days';
      }
  }
  return null;
}

/// The earliest return date the picker should offer for a request leaving on
/// [fromDate]. A general outing lasts at least a day, so it cannot come back
/// the day it leaves.
DateTime firstReturnDate(LeaveKind kind, DateTime fromDate) {
  final DateTime day = _dateOnly(fromDate);
  return switch (kind) {
    LeaveKind.general => day.add(const Duration(days: 1)),
    LeaveKind.vacation => day,
  };
}

/// The latest return date the picker should offer for a request leaving on
/// [fromDate].
DateTime lastReturnDate(LeaveKind kind, DateTime fromDate) {
  final DateTime day = _dateOnly(fromDate);
  return switch (kind) {
    LeaveKind.general => day.add(
      const Duration(days: generalOutingMaxSpanDays),
    ),
    LeaveKind.vacation => day.add(const Duration(days: vacationMaxDays - 1)),
  };
}

/// How far ahead the departure picker reaches.
int maxDaysAhead(LeaveKind kind) => switch (kind) {
  LeaveKind.general => generalOutingMaxDaysAhead,
  LeaveKind.vacation => vacationMaxDaysAhead,
};

DateTime _dateOnly(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

/// How soon a general outing may start. VTOP's page refuses anything sooner.
const Duration generalOutingMinNotice = Duration(hours: 24);

/// The shortest general outing. VTOP's page lets a same-day return through,
/// and VTOP then refuses it on submit with "Minimum 1 day (24 hours) leave
/// required."; exactly 24 hours is accepted.
const Duration generalOutingMinLength = Duration(hours: 24);

/// Days a general outing's return may fall after its departure date. Longer
/// trips are vacations.
const int generalOutingMaxSpanDays = 15;

/// The longest vacation, counting both the first and last day.
///
/// VTOP states it on the vacation page (21 at the time of writing) and the
/// Rust client checks the live number before submitting; this copy only
/// bounds the date picker.
const int vacationMaxDays = 21;

/// VTOP sets no limit on how far ahead a vacation may be requested; a date
/// picker needs one.
const int vacationMaxDaysAhead = 365;

/// How far ahead a general outing may be applied for.
///
/// The picker previously fell back to its default 720-day range, so an outing
/// could be requested two years out.
const int generalOutingMaxDaysAhead = 30;

/// Whether the weekend outing form should be offered at all.
///
/// Tuesday 00:00 → Saturday 23:59. Sunday and Monday are shut: VTOP returns the
/// page with the student fields missing entirely, so there is no request that
/// could be built — which is why this gates the UI rather than letting a submit
/// fail.
///
/// Saturday is included so a Monday outing can still be applied for on its own
/// deadline day — [weekendOutingDeadline] puts that at Saturday 23:59:59, and
/// stopping at Friday would have made that deadline unreachable.
bool isWeekendOutingFormOpen({DateTime? now}) {
  final int weekday = (now ?? DateTime.now()).weekday;
  return weekday >= DateTime.tuesday && weekday <= DateTime.saturday;
}

/// When the form next becomes available — the coming Tuesday, at midnight.
DateTime nextWeekendOutingFormOpening({DateTime? now}) {
  final DateTime moment = now ?? DateTime.now();
  final int daysUntilTuesday = (DateTime.tuesday - moment.weekday + 7) % 7;
  return DateTime(
    moment.year,
    moment.month,
    moment.day + (daysUntilTuesday == 0 ? 7 : daysUntilTuesday),
  );
}

/// What to tell a student on a day the app knows the form is shut.
const String weekendOutingFormWindowMessage =
    'Weekend outing applications are open from Tuesday 12:00 AM to '
    'Saturday 11:59 PM.';

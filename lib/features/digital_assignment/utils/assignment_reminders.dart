import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/utils/assignment_schedule.dart';

const String assignmentReminderPayloadPrefix = 'digital_assignment_reminder|';

enum AssignmentReminderOccurrence { dayBefore, dueDate }

class AssignmentReminder {
  const AssignmentReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String payload;
}

/// Plans the two 9 AM reminders for open assignments with a usable deadline.
///
/// The injected clock keeps the date-boundary and already-passed cases
/// deterministic in tests.
List<AssignmentReminder> buildAssignmentReminders(
  List<DigitalAssignment> assignments, {
  DateTime? now,
}) {
  final DateTime currentTime = now ?? DateTime.now();
  final List<AssignmentReminder> reminders = [];

  for (final assignment in assignments) {
    for (final detail in assignment.details) {
      if (getSubmissionState(detail.submissionStatus) !=
          SubmissionState.pending) {
        continue;
      }

      final DateTime? dueDate = parseAssignmentDueDate(detail.dueDate);
      if (dueDate == null) continue;

      final DateTime dueDateReminder = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
        9,
      );
      final DateTime dayBeforeReminder = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day - 1,
        9,
      );

      if (dayBeforeReminder.isAfter(currentTime)) {
        reminders.add(
          _reminder(
            assignment: assignment,
            detail: detail,
            dueDate: dueDate,
            occurrence: AssignmentReminderOccurrence.dayBefore,
            scheduledAt: dayBeforeReminder,
          ),
        );
      }

      if (dueDateReminder.isAfter(currentTime)) {
        reminders.add(
          _reminder(
            assignment: assignment,
            detail: detail,
            dueDate: dueDate,
            occurrence: AssignmentReminderOccurrence.dueDate,
            scheduledAt: dueDateReminder,
          ),
        );
      }
    }
  }

  return reminders;
}

AssignmentReminder _reminder({
  required DigitalAssignment assignment,
  required AssignmentDetail detail,
  required DateTime dueDate,
  required AssignmentReminderOccurrence occurrence,
  required DateTime scheduledAt,
}) {
  final bool isDueDate = occurrence == AssignmentReminderOccurrence.dueDate;
  final String identity =
      '${assignment.classId}|${detail.mcode}|${dueDate.year}-'
      '${dueDate.month}-${dueDate.day}|${occurrence.name}';
  return AssignmentReminder(
    id: _stableNotificationId(identity),
    title: isDueDate ? 'Assignment due today' : 'Assignment due tomorrow',
    body: '${assignment.courseCode}: ${detail.assignmentTitle}',
    scheduledAt: scheduledAt,
    payload: '$assignmentReminderPayloadPrefix$identity',
  );
}

int _stableNotificationId(String value) {
  var hash = 0x811c9dc5;
  for (final codeUnit in value.codeUnits) {
    hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}

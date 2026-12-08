import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/utils/assignment_reminders.dart';

AssignmentDetail detail({
  String dueDate = '22-Jul-2026',
  String submissionStatus = '',
  String mcode = 'DA-1',
  String title = 'Lab report',
}) => AssignmentDetail(
  serialNumber: '1',
  assignmentTitle: title,
  maxAssignmentMark: '10',
  assignmentWeightageMark: '10',
  dueDate: dueDate,
  canQpDownload: false,
  qpDownloadUrl: '',
  submissionStatus: submissionStatus,
  canUpdate: false,
  mcode: mcode,
  canDaDownload: false,
  daDownloadUrl: '',
);

DigitalAssignment assignment(List<AssignmentDetail> details) =>
    DigitalAssignment(
      serialNumber: '1',
      classId: 'class-1',
      courseCode: 'CSE1001',
      courseTitle: 'Programming',
      courseType: 'TH',
      faculty: 'Faculty',
      details: details,
    );

void main() {
  test('plans 9 AM reminders the day before and on the due date', () {
    final reminders = buildAssignmentReminders(
      [assignment([detail()])],
      now: DateTime(2026, 7, 20, 8),
    );

    expect(reminders, hasLength(2));
    expect(
      reminders.map((reminder) => reminder.scheduledAt).toList(),
      [DateTime(2026, 7, 21, 9), DateTime(2026, 7, 22, 9)],
    );
    expect(
      reminders.map((reminder) => reminder.title).toList(),
      ['Assignment due tomorrow', 'Assignment due today'],
    );
    expect(reminders.map((reminder) => reminder.id).toSet(), hasLength(2));
  });

  test('excludes submitted, missed, invalid, and past reminders', () {
    final reminders = buildAssignmentReminders(
      [
        assignment([
          detail(mcode: 'submitted', submissionStatus: '20 Jul 2026 9:00 AM'),
          detail(mcode: 'missed', submissionStatus: 'File Not Uploaded'),
          detail(mcode: 'invalid', dueDate: 'unknown'),
          detail(mcode: 'overdue', dueDate: '19-Jul-2026'),
        ]),
      ],
      now: DateTime(2026, 7, 20, 10),
    );

    expect(reminders, isEmpty);
  });

  test('skips an elapsed day-before alert but keeps a future due-day alert', () {
    final reminders = buildAssignmentReminders(
      [assignment([detail(dueDate: '21-Jul-2026')])],
      now: DateTime(2026, 7, 20, 10),
    );

    expect(reminders, hasLength(1));
    expect(reminders.single.scheduledAt, DateTime(2026, 7, 21, 9));
    expect(reminders.single.title, 'Assignment due today');
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/models/attendance.dart';
import 'package:vit_ap_student_app/features/home/utils/class_attendance_match.dart';

Attendance attendance({
  String classNumber = 'AP2026272000101',
  String courseCode = 'CSE4007',
  String courseType = 'Embedded Theory',
  String courseTypeCode = 'ETH',
  String courseSlot = 'A1',
  String percentage = '92',
  String attended = '23',
  String total = '25',
}) => Attendance(
  classNumber: classNumber,
  faculty: 'Test Faculty',
  courseId: 'AM_${courseCode}_00200',
  courseCode: courseCode,
  courseName: 'A course',
  courseType: courseType,
  courseTypeCode: courseTypeCode,
  courseSlot: courseSlot,
  attendedClasses: attended,
  totalClasses: total,
  attendancePercentage: percentage,
  betweenAttendancePercentage: percentage,
  debarStatus: 'Not Debarred',
);

void main() {
  group('findAttendanceForClass', () {
    test('uses class number when both sides carry one', () {
      final Attendance expected = attendance(
        classNumber: 'AP2026272000101',
        courseCode: 'CSE4007',
      );
      final Attendance other = attendance(
        classNumber: 'AP2026272000999',
        courseCode: 'CSE9999',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[other, expected],
          classNumber: ' AP2026272000101 ',
        ),
        same(expected),
      );
    });

    // The same course code has a separate row for each course type. A theory
    // class must not report its embedded lab's attendance, or the other way
    // around, even though the code is identical.
    test('keeps theory and lab rows with the same course code apart', () {
      final Attendance theory = attendance(
        classNumber: 'AP2026272000042',
        courseType: 'Embedded Theory',
        courseTypeCode: 'ETH',
        courseSlot: 'A1',
      );
      final Attendance lab = attendance(
        classNumber: 'AP2026272000235',
        courseType: 'Embedded Lab',
        courseTypeCode: 'ELA',
        courseSlot: 'L23+L24',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[theory, lab],
          courseCode: 'CSE4007',
          courseType: 'ETH',
        ),
        same(theory),
      );
      expect(
        findAttendanceForClass(
          attendances: <Attendance>[theory, lab],
          courseCode: 'CSE4007',
          courseType: 'ELA',
        ),
        same(lab),
      );
    });

    test('matches the demo spellings of theory and lab', () {
      final Attendance theory = attendance(
        courseCode: 'CSE3013',
        courseType: 'Theory',
        courseTypeCode: 'TH',
        courseSlot: 'A1',
      );
      final Attendance lab = attendance(
        courseCode: 'CSE3013',
        courseType: 'Lab',
        courseTypeCode: 'ELA',
        courseSlot: 'L39+L40',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[theory, lab],
          courseCode: 'CSE3013',
          courseType: 'Lab',
        ),
        same(lab),
      );
    });

    // No attendance has been stored yet, so the sheet must have nothing to show
    // rather than guessing from a course that merely looks similar.
    test('returns null when no attendance is stored yet', () {
      expect(
        findAttendanceForClass(
          attendances: const <Attendance>[],
          courseCode: 'CSE4007',
          courseType: 'ETH',
        ),
        isNull,
      );
    });

    test('returns null for a timetable course missing from attendance', () {
      final Attendance other = attendance(
        courseCode: 'CSE3009',
        courseSlot: 'A1',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[other],
          courseCode: 'CSE4007',
          courseType: 'ETH',
          slot: 'B2',
        ),
        isNull,
      );
    });

    // A course replacement followed by a timetable-only refresh keeps the old
    // course in the same slot. An explicit code that is absent from attendance
    // is a mismatch, so the sheet must not show the replaced course's mark.
    test('does not borrow a different course from the same slot', () {
      final Attendance previous = attendance(
        courseCode: 'CSE3009',
        courseSlot: 'A1',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[previous],
          courseCode: 'CSE4007',
          courseType: 'ETH',
          slot: 'A1',
        ),
        isNull,
      );
    });

    // Some timetable rows put a slot in the course-code position instead of a
    // code. The slot is unique per course for the semester, so it is the key
    // that still finds the right attendance row.
    test('falls back to slot tokens for slot-based course codes', () {
      final Attendance lab = attendance(
        courseCode: 'CSE4007',
        courseType: 'Embedded Lab',
        courseTypeCode: 'ELA',
        courseSlot: 'L23+L24',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[lab],
          courseCode: 'L23+L24',
          courseType: 'ELA',
          slot: 'L23+L24 -',
        ),
        same(lab),
      );
    });

    // Restricting the fallback must not break rows with no code at all, or
    // rows whose course-code cell holds a single slot token.
    test('keeps the slot fallback when no course code is stored', () {
      final Attendance lab = attendance(
        courseCode: 'CSE4007',
        courseType: 'Embedded Lab',
        courseTypeCode: 'ELA',
        courseSlot: 'L23+L24',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[lab],
          courseType: 'ELA',
          slot: 'L23+L24 -',
        ),
        same(lab),
      );
    });

    test('keeps the slot fallback for a single-token slot course code', () {
      final Attendance theory = attendance(
        courseCode: 'CSE3011',
        courseSlot: 'A1',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[theory],
          courseCode: 'A1',
          courseType: 'ETH',
          slot: 'A1',
        ),
        same(theory),
      );
    });

    test('does not guess between two rows sharing a code and unknown type', () {
      final Attendance theory = attendance(courseTypeCode: 'ETH');
      final Attendance lab = attendance(
        courseTypeCode: 'ELA',
        courseSlot: 'L23',
      );

      expect(
        findAttendanceForClass(
          attendances: <Attendance>[theory, lab],
          courseCode: 'CSE4007',
        ),
        isNull,
      );
    });
  });

  group('attendanceStandingFor', () {
    // The attendance page already treats anything under 75 percent as low. The
    // sheet must not invent a different pass mark.
    test('marks the page threshold and the comfortable line', () {
      expect(attendanceStandingFor(74.9), AttendanceStanding.belowThreshold);
      expect(attendanceStandingFor(75), AttendanceStanding.nearThreshold);
      expect(attendanceStandingFor(79.9), AttendanceStanding.nearThreshold);
      expect(attendanceStandingFor(80), AttendanceStanding.safe);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/utils/attendance_standing.dart';

void main() {
  group('attendanceStandingFor', () {
    // The attendance page treats anything under 75 percent as low. The class
    // sheet must not invent a different pass mark.
    test('marks the threshold and the comfortable line', () {
      expect(attendanceStandingFor(74.9), AttendanceStanding.belowThreshold);
      expect(attendanceStandingFor(75), AttendanceStanding.nearThreshold);
      expect(attendanceStandingFor(79.9), AttendanceStanding.nearThreshold);
      expect(attendanceStandingFor(80), AttendanceStanding.safe);
    });
  });

  group('isLowAttendance', () {
    test('is below the threshold', () {
      expect(isLowAttendance(74.9), isTrue);
      expect(isLowAttendance(75), isFalse);
    });

    // A course with no classes held reports 0 percent. Flagging it as low
    // would tell a student they are short on a course that has not started.
    test('does not flag a course with nothing held yet', () {
      expect(isLowAttendance(0), isFalse);
    });
  });
}

import 'package:vit_ap_student_app/core/constants/attendance_constants.dart';

/// Where a subject's attendance sits relative to [attendanceThreshold].
enum AttendanceStanding { safe, nearThreshold, belowThreshold }

AttendanceStanding attendanceStandingFor(double percentage) {
  if (percentage >= comfortableAttendanceThreshold) {
    return AttendanceStanding.safe;
  }
  if (percentage >= attendanceThreshold) {
    return AttendanceStanding.nearThreshold;
  }
  return AttendanceStanding.belowThreshold;
}

/// Whether [percentage] is under the threshold. Zero means nothing has been
/// held yet rather than every class missed, so it does not count as low.
bool isLowAttendance(double percentage) =>
    percentage > 0 && percentage < attendanceThreshold;

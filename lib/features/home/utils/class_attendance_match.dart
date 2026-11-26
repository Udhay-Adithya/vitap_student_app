import 'package:vit_ap_student_app/core/models/attendance.dart';

/// The percentage the attendance page treats as the minimum safe mark.
const double attendanceThreshold = 75;

/// Just above [attendanceThreshold], still safe but worth a softer status than
/// a subject comfortably above the line.
const double comfortableAttendanceThreshold = 80;

/// Where a subject's attendance sits relative to the page's 75 percent rule.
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

/// The families a timetable row and an attendance record must agree on.
enum CourseTypeFamily { theory, lab, project, unknown }

/// Maps VTOP's several spellings of a course type onto one family.
///
/// Timetable rows use codes such as `ETH` / `ELA`, attendance rows carry both a
/// code and a description such as `Embedded Lab`, and bundled demo data spells
/// them out as `Theory` / `Lab`. Matching on the family keeps an embedded theory
/// class from being answered with its embedded lab's attendance.
CourseTypeFamily courseTypeFamily(String? raw) {
  final String key = (raw ?? '').toLowerCase().replaceAll(
    RegExp('[^a-z0-9]'),
    '',
  );

  switch (key) {
    case 'eth':
    case 'th':
    case 'theory':
    case 'theoryonly':
    case 'embeddedtheory':
      return CourseTypeFamily.theory;
    case 'ela':
    case 'lo':
    case 'lab':
    case 'labs':
    case 'labonly':
    case 'embeddedlab':
      return CourseTypeFamily.lab;
    case 'pjt':
    case 'project':
    case 'projectonly':
      return CourseTypeFamily.project;
    default:
      return CourseTypeFamily.unknown;
  }
}

/// The stored attendance row for a timetable class, or null when none matches.
///
/// A class number is the strongest key when both sides carry one. Timetable
/// rows currently do not, so the normal path is course code plus course type:
/// the same course code can have separate theory and lab attendance rows, and
/// answering one with the other is worse than showing no attendance at all.
/// Slot tokens are the fallback for rows with no course code, or whose course
/// code is itself a slot code (for example `L23+L24`), and disambiguate a code
/// shared by both parts. An explicit code missing from attendance is a mismatch:
/// refreshing the timetable keeps the old attendance row in the same slot, and
/// borrowing that row would report a replaced course's percentage.
Attendance? findAttendanceForClass({
  required List<Attendance> attendances,
  String? classNumber,
  String? courseCode,
  String? courseType,
  String? slot,
}) {
  final String number = _normalizedClassNumber(classNumber);

  if (number.isNotEmpty) {
    final List<Attendance> byNumber = attendances
        .where(
          (Attendance attendance) =>
              _normalizedClassNumber(attendance.classNumber) == number,
        )
        .toList();
    final List<Attendance> narrowed = _narrowByCodeAndType(
      byNumber,
      courseCode,
      courseType,
    );
    if (narrowed.length == 1) return narrowed.single;
    if (byNumber.length == 1) return byNumber.single;
    if (byNumber.length > 1) return null;
  }

  final List<Attendance> byCode = _narrowByCodeAndType(
    attendances,
    courseCode,
    courseType,
  );
  if (byCode.length == 1) return byCode.single;
  if (byCode.length > 1) {
    final List<Attendance> byCodeAndSlot = _narrowBySlot(
      byCode,
      slot,
      courseType,
    );
    return byCodeAndSlot.length == 1 ? byCodeAndSlot.single : null;
  }

  if (_normalizedCourseCode(courseCode).isNotEmpty &&
      !_isSlotBasedCourseCode(courseCode)) {
    return null;
  }

  final List<Attendance> bySlot = _narrowBySlot(attendances, slot, courseType);
  return bySlot.length == 1 ? bySlot.single : null;
}

/// Whether a course-code cell holds a slot code instead of a course code.
///
/// VTOP uses slot codes such as `A1`, `L23+L24` or `C1+TCC1` in that cell when
/// there is no course code for the row. Course codes carry a four-digit number,
/// so a one to three letter prefix with at most two digits is a slot code.
bool _isSlotBasedCourseCode(String? courseCode) {
  final Iterable<String> parts = (courseCode ?? '')
      .toUpperCase()
      .split(RegExp('[^A-Z0-9]+'))
      .where((String part) => part.isNotEmpty);
  return parts.isNotEmpty &&
      parts.every(RegExp(r'^[A-Z]{1,3}[0-9]{1,2}$').hasMatch);
}

String _normalizedClassNumber(String? value) =>
    (value ?? '').trim().toUpperCase();

String _normalizedCourseCode(String? value) =>
    (value ?? '').toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

/// Every slot token in a value such as `L23+L24 -` or `C1+TCC1`.
Set<String> _slotTokens(String? value) {
  final String raw = (value ?? '').toUpperCase();
  return RegExp(
    '[A-Z]+\\d+',
  ).allMatches(raw).map((RegExpMatch match) => match.group(0)!).toSet();
}

List<Attendance> _narrowByCodeAndType(
  List<Attendance> attendances,
  String? courseCode,
  String? courseType,
) {
  final String code = _normalizedCourseCode(courseCode);
  if (code.isEmpty) return const <Attendance>[];

  final CourseTypeFamily family = courseTypeFamily(courseType);
  return attendances.where((Attendance attendance) {
    if (_normalizedCourseCode(attendance.courseCode) != code) return false;
    return _familiesCompatible(family, _attendanceFamily(attendance));
  }).toList();
}

List<Attendance> _narrowBySlot(
  List<Attendance> attendances,
  String? slot,
  String? courseType,
) {
  final Set<String> tokens = _slotTokens(slot);
  if (tokens.isEmpty) return const <Attendance>[];

  final CourseTypeFamily family = courseTypeFamily(courseType);
  return attendances.where((Attendance attendance) {
    final Set<String> attendanceTokens = _slotTokens(attendance.courseSlot);
    if (attendanceTokens.intersection(tokens).isEmpty) return false;
    return _familiesCompatible(family, _attendanceFamily(attendance));
  }).toList();
}

CourseTypeFamily _attendanceFamily(Attendance attendance) {
  final CourseTypeFamily fromCode = courseTypeFamily(attendance.courseTypeCode);
  if (fromCode != CourseTypeFamily.unknown) return fromCode;
  return courseTypeFamily(attendance.courseType);
}

bool _familiesCompatible(
  CourseTypeFamily classFamily,
  CourseTypeFamily attendanceFamily,
) {
  if (classFamily == CourseTypeFamily.unknown) return true;
  if (attendanceFamily == CourseTypeFamily.unknown) return true;
  return classFamily == attendanceFamily;
}

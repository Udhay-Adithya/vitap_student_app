import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:objectbox/objectbox.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/core/models/attendance.dart';
import 'package:vit_ap_student_app/core/models/capstone_attendance.dart';
import 'package:vit_ap_student_app/core/models/exam_schedule.dart';
import 'package:vit_ap_student_app/core/models/mark.dart';
import 'package:vit_ap_student_app/core/models/profile.dart';
import 'package:vit_ap_student_app/core/models/timetable.dart';
import 'package:vit_ap_student_app/core/models/user.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/features/account/repository/account_remote_repository.dart';
import 'package:vit_ap_student_app/features/attendance/repository/attendance_remote_repository.dart';
import 'package:vit_ap_student_app/features/attendance/viewmodel/attendance_viewmodel.dart';
import 'package:vit_ap_student_app/features/auth/model/semester_switch.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_remote_repository.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

import '../../helpers/object_box_test_store.dart';
import '../../helpers/provider_harness.dart';

class _FakeAuthRepository extends Fake implements AuthRemoteRepository {}

class _FakeAccountRepository extends Fake implements AccountRemoteRepository {
  Either<Failure, User> Function(String semSubId)? respond;

  @override
  Future<Either<Failure, User>> syncUser({
    required String registrationNumber,
    required String password,
    required String semSubId,
  }) async {
    return respond?.call(semSubId) ?? Right(newUser());
  }
}

class _FakeAttendanceRepository extends Fake
    implements AttendanceRemoteRepository {
  Completer<Either<Failure, AttendanceFetch>>? pending;

  @override
  Future<Either<Failure, AttendanceFetch>> fetchAttendance({
    required String registrationNumber,
    required String password,
    required String semSubId,
  }) {
    return pending?.future ??
        Future.value(
          const Right((attendances: <Attendance>[], capstone: null)),
        );
  }
}

Attendance _attendance(String courseCode) => Attendance(
  classNumber: '1',
  faculty: 'Someone',
  courseId: 'AM_$courseCode',
  courseCode: courseCode,
  courseName: 'A course',
  courseType: 'Theory Only',
  courseTypeCode: 'TH',
  courseSlot: 'A1',
  attendedClasses: '10',
  totalClasses: '10',
  attendancePercentage: '100',
  betweenAttendancePercentage: '100',
  debarStatus: '',
);

User _userWith(String courseCode) => User(
  profile: ToOne<Profile>(),
  attendance: ToMany<Attendance>(items: [_attendance(courseCode)]),
  timetable: ToOne<Timetable>(),
  examSchedule: ToMany<ExamSchedule>(items: []),
  marks: ToMany<Mark>(items: []),
  capstoneAttendance: ToOne<CapstoneAttendance>(),
);

const SemesterInfo _newSemester = SemesterInfo(
  id: 'NEW',
  name: 'Winter Semester 2026-27',
);

void main() {
  group(
    'a refresh racing a semester switch',
    () {
      late TestDependencies deps;
      late _FakeAccountRepository account;
      late _FakeAttendanceRepository attendance;

      ProviderContainer harness() {
        deps = testDependencies(credentials: testCredentials(semSubId: 'OLD'));
        account = _FakeAccountRepository();
        attendance = _FakeAttendanceRepository();
        final container = ProviderContainer(
          overrides: [
            ...deps.overrides,
            authRemoteRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(),
            ),
            accountRemoteRepositoryProvider.overrideWithValue(account),
            attendanceRemoteRepositoryProvider.overrideWithValue(attendance),
          ],
        );
        addTearDown(container.dispose);
        container.listen(semesterViewModelProvider, (_, _) {});
        container.listen(attendanceViewModeProvider, (_, _) {});
        return container;
      }

      /// The bug this locks down: a refresh captures the old credentials and
      /// user graph before it awaits. If a switch commits while it is in
      /// flight, its result must not write the old graph back over the new
      /// semester.
      test(
        'drops an attendance refresh that finishes after a switch',
        () async {
          final ref = harness();
          await ref
              .read(currentUserProvider.notifier)
              .loginUser(_userWith('OLD'), testCredentials(semSubId: 'OLD'));

          final held = Completer<Either<Failure, AttendanceFetch>>();
          attendance.pending = held;

          final refresh = ref
              .read(attendanceViewModeProvider.notifier)
              .refreshAttendance();
          await pumpEventQueue();

          account.respond = (_) => Right(_userWith('NEW'));
          final outcome = await ref
              .read(semesterViewModelProvider.notifier)
              .selectForSwitch(_newSemester);
          expect(outcome, isA<SemesterSwitchSucceeded>());

          held.complete(
            Right((attendances: [_attendance('OLD-STALE')], capstone: null)),
          );
          await refresh;

          expect(
            ref
                .read(currentUserProvider)
                ?.attendance
                .map((row) => row.courseCode),
            ['NEW'],
          );
          expect(deps.secureStorage.saved?.semSubId, 'NEW');
          // The stale list is not shown either; the page falls back to the new
          // graph on the credentials.
          expect(ref.read(attendanceViewModeProvider), isNull);
        },
      );
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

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
import 'package:vit_ap_student_app/features/auth/model/semester_switch.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_remote_repository.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';
import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/repository/digital_assignment_remote_repository.dart';
import 'package:vit_ap_student_app/features/digital_assignment/viewmodel/digital_assignment_viewmodel.dart';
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

class _FakeAssignmentRepository extends Fake
    implements DigitalAssignmentRemoteRepository {
  final List<String> requestedSemesters = [];

  /// Holds the first request open so a switch can commit while it is in flight.
  Completer<Either<Failure, List<DigitalAssignment>>>? held;

  @override
  Future<Either<Failure, List<DigitalAssignment>>> fetchDigitalAssignments({
    required String registrationNumber,
    required String password,
    required String semSubId,
  }) {
    requestedSemesters.add(semSubId);
    if (semSubId == 'OLD' && held != null) return held!.future;
    return Future.value(Right([_assignment(semSubId)]));
  }
}

DigitalAssignment _assignment(String courseCode) => DigitalAssignment(
  serialNumber: '1',
  classId: '1',
  courseCode: courseCode,
  courseTitle: 'A course',
  courseType: 'Theory Only',
  faculty: 'Someone',
  details: const [],
);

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
    'digital assignments and a semester switch',
    () {
      late TestDependencies deps;
      late _FakeAccountRepository account;
      late _FakeAssignmentRepository assignments;

      ProviderContainer harness() {
        deps = testDependencies(credentials: testCredentials(semSubId: 'OLD'));
        account = _FakeAccountRepository();
        assignments = _FakeAssignmentRepository();
        final container = ProviderContainer(
          overrides: [
            ...deps.overrides,
            authRemoteRepositoryProvider.overrideWithValue(
              _FakeAuthRepository(),
            ),
            accountRemoteRepositoryProvider.overrideWithValue(account),
            digitalAssignmentRemoteRepositoryProvider.overrideWithValue(
              assignments,
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(semesterViewModelProvider, (_, _) {});
        // The page watches this provider, which is what keeps the auto-disposed
        // notifier and its generation listener alive.
        container.listen(digitalAssignmentViewModelProvider, (_, _) {});
        return container;
      }

      /// The bug this locks down: assignments are not part of the stored user
      /// graph, so a switch left the previous semester's list on screen and an
      /// in-flight fetch could write it back after the new semester had loaded.
      test('reloads for the new semester and drops the old fetch', () async {
        final ref = harness();
        await ref
            .read(currentUserProvider.notifier)
            .loginUser(_userWith('OLD'), testCredentials(semSubId: 'OLD'));

        final inFlight = Completer<Either<Failure, List<DigitalAssignment>>>();
        assignments.held = inFlight;

        final oldRefresh = ref
            .read(digitalAssignmentViewModelProvider.notifier)
            .refreshDigitalAssignments();
        await pumpEventQueue();
        expect(assignments.requestedSemesters, ['OLD']);

        account.respond = (_) => Right(_userWith('NEW'));
        final outcome = await ref
            .read(semesterViewModelProvider.notifier)
            .selectForSwitch(_newSemester);
        expect(outcome, isA<SemesterSwitchSucceeded>());

        // The generation change started a fetch for the semester now stored.
        await pumpEventQueue();
        expect(assignments.requestedSemesters, ['OLD', 'NEW']);
        expect(
          ref
              .read(digitalAssignmentViewModelProvider)
              ?.value
              ?.map((assignment) => assignment.courseCode),
          ['NEW'],
        );

        // The older fetch finishes last. Its list belongs to the old semester
        // and must not replace the one now on screen.
        inFlight.complete(Right([_assignment('OLD-STALE')]));
        await oldRefresh;

        expect(
          ref
              .read(digitalAssignmentViewModelProvider)
              ?.value
              ?.map((assignment) => assignment.courseCode),
          ['NEW'],
        );
      });
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

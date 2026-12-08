import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:objectbox/objectbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:vit_ap_student_app/features/auth/repository/auth_local_repository.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_remote_repository.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

import '../../helpers/object_box_test_store.dart';
import '../../helpers/provider_harness.dart';

class _FakeAuthRepository extends Fake implements AuthRemoteRepository {
  int fetchCalls = 0;
  Future<void>? gate;

  @override
  Future<Either<Failure, List<SemesterInfo>>> fetchSemesters({
    required String registrationNumber,
    required String password,
  }) async {
    fetchCalls++;
    if (gate != null) await gate;
    return const Right([
      SemesterInfo(id: 'REMOTE', name: 'Winter Semester 2026-27'),
    ]);
  }
}

class _FakeAccountRepository extends Fake implements AccountRemoteRepository {
  int syncCalls = 0;
  String? lastSemSubId;
  Either<Failure, User> Function(String semSubId)? respond;
  Future<Either<Failure, User>>? pending;
  final Map<String, Future<Either<Failure, User>>> pendingFor = {};

  @override
  Future<Either<Failure, User>> syncUser({
    required String registrationNumber,
    required String password,
    required String semSubId,
  }) async {
    syncCalls++;
    lastSemSubId = semSubId;
    if (pendingFor[semSubId] case final future?) return future;
    if (pending != null) return pending!;
    return respond?.call(semSubId) ?? Right(newUser());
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
    'SemesterViewModel switching',
    () {
      late TestDependencies deps;
      late _FakeAuthRepository remote;
      late _FakeAccountRepository account;

      ProviderContainer harness({bool listen = true}) {
        deps = testDependencies(credentials: testCredentials(semSubId: 'OLD'));
        remote = _FakeAuthRepository();
        account = _FakeAccountRepository();
        final container = ProviderContainer(
          overrides: [
            ...deps.overrides,
            authRemoteRepositoryProvider.overrideWithValue(remote),
            accountRemoteRepositoryProvider.overrideWithValue(account),
          ],
        );
        addTearDown(container.dispose);
        // Auto-disposed: without a listener the notifier is torn down between
        // reads and its state reads back as null. The sheet being open is
        // exactly this subscription.
        if (listen) container.listen(semesterViewModelProvider, (_, _) {});
        return container;
      }

      Future<void> seedOldSemester(ProviderContainer ref, User user) async {
        await ref
            .read(currentUserProvider.notifier)
            .loginUser(user, testCredentials(semSubId: 'OLD'));

        final local = ref.read(authLocalRepositoryProvider);
        await local.saveSemesters(const [
          SemesterInfo(id: 'OLD', name: 'Fall Semester 2026-27'),
          _newSemester,
        ]);
        await local.setSelectedSemester('OLD');
      }

      /// The bug this locks down: the switch moved the stored semester but
      /// only the page that opened the sheet refreshed, so home, attendance,
      /// timetable and marks kept the old semester's graph. One fetch of the
      /// new semester must replace the stored graph and both semester stores.
      test('a successful switch replaces the whole stored graph', () async {
        final ref = harness();
        await seedOldSemester(ref, _userWith('OLD'));
        account.respond = (_) => Right(_userWith('NEW'));

        final outcome = await ref
            .read(semesterViewModelProvider.notifier)
            .selectForSwitch(_newSemester);

        expect(outcome, isA<SemesterSwitchSucceeded>());
        expect(account.syncCalls, 1);
        expect(account.lastSemSubId, 'NEW');
        expect(deps.secureStorage.saved?.semSubId, 'NEW');
        expect(
          ref
              .read(currentUserProvider)
              ?.attendance
              .map((attendance) => attendance.courseCode),
          ['NEW'],
        );

        final selected = await ref
            .read(authLocalRepositoryProvider)
            .getSelectedSemester();
        expect(selected.fold((_) => null, (semester) => semester?.id), 'NEW');

        // The old attendance row was replaced, not appended to or orphaned.
        expect(deps.store.count<Attendance>(), 1);
      });

      /// The bug this locks down: a failed fetch or a dismissed OTP used to
      /// leave semSubId at the new semester while the stored graph still came
      /// from the old one. Nothing may be written when the fetch fails.
      test('a failed switch keeps the old id and old graph', () async {
        final ref = harness();
        await seedOldSemester(ref, _userWith('OLD'));
        account.respond = (_) => Left(Failure('VTOP refused'));

        final outcome = await ref
            .read(semesterViewModelProvider.notifier)
            .selectForSwitch(_newSemester);

        expect(outcome, isA<SemesterSwitchFailed>());
        expect(deps.secureStorage.saved?.semSubId, 'OLD');
        expect(
          ref
              .read(currentUserProvider)
              ?.attendance
              .map((attendance) => attendance.courseCode),
          ['OLD'],
        );

        final selected = await ref
            .read(authLocalRepositoryProvider)
            .getSelectedSemester();
        expect(selected.fold((_) => null, (semester) => semester?.id), 'OLD');

        expect(deps.store.count<Attendance>(), 1);
      });

      /// The bug this locks down: a switch that started before a logout used
      /// to finish by rewriting the cleared credentials and recreating the
      /// signed-out student's graph. An abandoned switch must write nothing.
      test('a switch that finishes after logout is discarded', () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final ref = harness();
        await seedOldSemester(ref, _userWith('OLD'));

        final response = Completer<Either<Failure, User>>();
        account.pending = response.future;

        final switching = ref
            .read(semesterViewModelProvider.notifier)
            .selectForSwitch(_newSemester);
        await pumpEventQueue();

        await ref.read(currentUserProvider.notifier).logout();
        expect(deps.secureStorage.saved, isNull);

        response.complete(Right(_userWith('NEW')));
        final outcome = await switching;

        expect(outcome, isA<SemesterSwitchAbandoned>());
        expect(ref.read(currentUserProvider), isNull);
        expect(deps.secureStorage.saved, isNull);
        expect(deps.store.count<Attendance>(), 0);
      });

      /// Tapping the semester already in use must not fetch (which can demand
      /// an OTP), rewrite credentials or replace the graph.
      test('selecting the current semester does nothing', () async {
        final ref = harness();
        await seedOldSemester(ref, _userWith('OLD'));
        final before = ref.read(currentUserProvider);

        final outcome = await ref
            .read(semesterViewModelProvider.notifier)
            .selectForSwitch(
              const SemesterInfo(id: 'OLD', name: 'Fall Semester 2026-27'),
            );

        expect(outcome, isA<SemesterSwitchUnchanged>());
        expect(account.syncCalls, 0);
        expect(deps.secureStorage.saved?.semSubId, 'OLD');
        expect(ref.read(currentUserProvider), same(before));
      });

      /// Opening the sheet must not reach VTOP when the list is already stored:
      /// a fetch can demand an OTP, and this one is only a picker.
      test('uses cached semesters without contacting VTOP', () async {
        final ref = harness();
        await ref.read(authLocalRepositoryProvider).saveSemesters(const [
          SemesterInfo(id: 'CACHED', name: 'Fall Semester 2026-27'),
        ]);

        final currentId = await ref
            .read(semesterViewModelProvider.notifier)
            .loadForSwitch();

        expect(currentId, 'OLD');
        expect(remote.fetchCalls, 0);
        expect(ref.read(semesterViewModelProvider)?.value?.map((s) => s.id), [
          'CACHED',
        ]);
      });

      /// The list is cache-first, so a semester VTOP opened after the last
      /// login never appeared. "Check for new semesters" must reach VTOP even
      /// with a cached list, and store what it finds.
      test('an explicit refresh fetches even with a cached list', () async {
        final ref = harness();
        await ref.read(authLocalRepositoryProvider).saveSemesters(const [
          SemesterInfo(id: 'CACHED', name: 'Fall Semester 2026-27'),
        ]);

        await ref
            .read(semesterViewModelProvider.notifier)
            .loadForSwitch(refresh: true);

        expect(remote.fetchCalls, 1);
        expect(ref.read(semesterViewModelProvider)?.value?.map((s) => s.id), [
          'REMOTE',
        ]);
      });

      /// Two picks in flight: whichever commits first wins, and the other one,
      /// started against the same generation, must not write over it.
      test('an older switch landing after a newer one is dropped', () async {
        final ref = harness();
        await seedOldSemester(ref, _userWith('OLD'));
        final older = Completer<Either<Failure, User>>();
        account.pendingFor['NEW'] = older.future;
        const newer = SemesterInfo(id: 'NEWER', name: 'Summer Semester 2027');
        final vm = ref.read(semesterViewModelProvider.notifier);

        final first = vm.selectForSwitch(_newSemester);
        await pumpEventQueue();
        final second = await vm.selectForSwitch(newer);
        older.complete(Right(_userWith('STALE')));

        expect(second, isA<SemesterSwitchSucceeded>());
        expect(await first, isA<SemesterSwitchAbandoned>());
        expect(deps.secureStorage.saved?.semSubId, 'NEWER');
      });

      /// Replacing the cached list used to recreate every row unselected, so
      /// merely checking for new semesters forgot the one in use.
      test('checking for new semesters keeps the selected one', () async {
        final local = harness().read(authLocalRepositoryProvider);
        await local.saveSemesters(const [
          SemesterInfo(id: 'REMOTE', name: 'Winter Semester 2026-27'),
          SemesterInfo(id: 'OTHER', name: 'Fall Semester 2026-27'),
        ]);
        await local.setSelectedSemester('REMOTE');

        await local.saveSemesters(const [
          SemesterInfo(id: 'REMOTE', name: 'Winter Semester 2026-27'),
          SemesterInfo(id: 'NEWEST', name: 'Summer Semester 2027'),
        ]);

        final selected = await local.getSelectedSemester();
        expect(selected.fold((_) => null, (s) => s?.id), 'REMOTE');
      });

      /// Closing the sheet mid-fetch removed the notifier's only listener and
      /// disposed it before the result was assigned, which threw.
      test('closing the picker mid-fetch does not throw', () async {
        final ref = harness(listen: false);
        final gate = Completer<void>();
        remote.gate = gate.future;
        final sheet = ref.listen(semesterViewModelProvider, (_, _) {});

        final loading = ref
            .read(semesterViewModelProvider.notifier)
            .loadForSwitch(refresh: true);
        await pumpEventQueue();
        sheet.close();
        await pumpEventQueue();
        gate.complete();

        await expectLater(loading, completes);
      });

      /// With nothing stored the picker has to fetch once, from the explicit
      /// tap that opened it. The result is cached for the next open.
      test('fetches once when nothing is stored', () async {
        final ref = harness();

        await ref.read(semesterViewModelProvider.notifier).loadForSwitch();

        expect(remote.fetchCalls, 1);
        expect(ref.read(semesterViewModelProvider)?.value?.map((s) => s.id), [
          'REMOTE',
        ]);
        final cached = await ref
            .read(authLocalRepositoryProvider)
            .getSemesters();
        expect(cached.fold((_) => null, (s) => s.map((e) => e.id)), ['REMOTE']);
      });
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/core/models/credentials.dart';
import 'package:vit_ap_student_app/core/models/user.dart';
import 'package:vit_ap_student_app/core/providers/session_write_lock.dart';
import 'package:vit_ap_student_app/features/auth/model/semester_switch.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

import '../../helpers/provider_harness.dart';

const SemesterInfo _newSemester = SemesterInfo(
  id: 'NEW',
  name: 'Winter Semester 2026-27',
);

Credentials _credentials({String semSubId = 'OLD'}) =>
    testCredentials(semSubId: semSubId);

void main() {
  group('switchSemester', () {
    /// The switch used to write the new semester id and leave the old data in
    /// place. A successful fetch must be the only thing that gets to commit,
    /// and it must replace the whole graph with the fetched one.
    test('commits the fetched graph only after a successful fetch', () async {
      final user = newUser();
      final committedCredentials = <Credentials>[];
      final committedUsers = <User>[];

      final outcome = await switchSemester(
        semester: _newSemester,
        credentials: _credentials(),
        fetch: (semSubId) async => Right(user),
        commit: (credentials, fetched) async {
          committedCredentials.add(credentials);
          committedUsers.add(fetched);
        },
        rollback: (_) async => fail('a successful fetch must not roll back'),
      );

      expect(outcome, isA<SemesterSwitchSucceeded>());
      expect(committedCredentials.single.semSubId, 'NEW');
      expect(committedUsers.single, same(user));
    });

    /// The bug this locks down: a failed fetch or a dismissed OTP used to
    /// leave the stored semester pointing at the new id while every page still
    /// held the old semester's data. Neither side may move on a failure.
    test('keeps the old semester when the fetch fails', () async {
      final outcome = await switchSemester(
        semester: _newSemester,
        credentials: _credentials(),
        fetch: (_) async => Left(Failure('VTOP refused the semester')),
        commit: (_, _) async => fail('a failed fetch must not commit'),
        rollback: (_) async => fail('a failed fetch must not roll back'),
      );

      expect(outcome, isA<SemesterSwitchFailed>());
      expect(
        (outcome as SemesterSwitchFailed).message,
        'VTOP refused the semester',
      );
    });

    /// Tapping the semester already in use is not a switch: it must not reach
    /// VTOP (which can demand an OTP) or rewrite anything.
    test('does nothing when the picked semester is already selected', () async {
      final outcome = await switchSemester(
        semester: const SemesterInfo(id: 'OLD', name: 'Fall Semester 2026-27'),
        credentials: _credentials(),
        fetch: (_) async => fail('the current semester must not be fetched'),
        commit: (_, _) async => fail('the current semester must not commit'),
        rollback: (_) async => fail('the current semester must not roll back'),
      );

      expect(outcome, isA<SemesterSwitchUnchanged>());
    });

    /// The bug this locks down: a logout during the fetch used to let the
    /// switch commit onto the cleared session. Once the session generation
    /// has moved, neither the commit nor a rollback may run.
    test(
      'discards the result when the session changed during the fetch',
      () async {
        final outcome = await switchSemester(
          semester: _newSemester,
          credentials: _credentials(),
          isCurrent: () => false,
          fetch: (_) async => Right(newUser()),
          commit: (_, _) async => fail('a stale switch must not commit'),
          rollback: (_) async => fail('a stale switch must not roll back'),
        );

        expect(outcome, isA<SemesterSwitchAbandoned>());
      },
    );

    /// The bug this locks down: the session was checked once, before the
    /// commit's awaited writes, so a logout landing between those writes was
    /// undone by them. The check and the writes now share one exclusive
    /// section, and a logout queued behind it runs only after the commit.
    test('a logout queued during the commit runs after it', () async {
      final lock = SessionWriteLock();
      final events = <String>[];
      final midCommit = Completer<void>();
      final finishCommit = Completer<void>();
      var current = true;

      final switching = switchSemester(
        semester: _newSemester,
        credentials: _credentials(),
        isCurrent: () => current,
        exclusive: lock.run,
        fetch: (_) async => Right(newUser()),
        commit: (_, _) async {
          events.add('credentials written');
          midCommit.complete();
          await finishCommit.future;
          events.add('graph written');
        },
        rollback: (_) async => fail('a successful commit must not roll back'),
      );

      await midCommit.future;
      current = false;
      final logout = lock.run(() async => events.add('logout cleared'));
      await pumpEventQueue();
      expect(events, ['credentials written']);

      finishCommit.complete();
      await Future.wait([switching, logout]);
      expect(events, [
        'credentials written',
        'graph written',
        'logout cleared',
      ]);
    });

    /// A logout that already holds the section when the fetch returns has
    /// moved the session on, so the switch must write nothing at all.
    test('a switch waiting behind a logout is abandoned', () async {
      final lock = SessionWriteLock();
      final logoutRunning = Completer<void>();
      final finishLogout = Completer<void>();
      var current = true;

      final logout = lock.run(() async {
        current = false;
        logoutRunning.complete();
        await finishLogout.future;
      });
      await logoutRunning.future;

      final switching = switchSemester(
        semester: _newSemester,
        credentials: _credentials(),
        isCurrent: () => current,
        exclusive: lock.run,
        fetch: (_) async => Right(newUser()),
        commit: (_, _) async => fail('a stale switch must not commit'),
        rollback: (_) async => fail('a stale switch must not roll back'),
      );

      finishLogout.complete();
      await logout;
      expect(await switching, isA<SemesterSwitchAbandoned>());
    });

    /// A write that fails after the fetch must put the old id back, or the
    /// stored semester and the data on screen disagree again.
    test('rolls back the semester when the commit fails', () async {
      final rolledBack = <Credentials>[];

      final outcome = await switchSemester(
        semester: _newSemester,
        credentials: _credentials(),
        fetch: (_) async => Right(newUser()),
        commit: (_, _) async => throw StateError('keychain refused the write'),
        rollback: (previous) async => rolledBack.add(previous),
      );

      expect(outcome, isA<SemesterSwitchFailed>());
      expect(rolledBack.single.semSubId, 'OLD');
    });
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/features/home/model/general_outing_report.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/repository/outing_remote_repository.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_reports_viewmodel.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_submission_viewmodel.dart';

import '../../helpers/object_box_test_store.dart';
import '../../helpers/provider_harness.dart';

/// Records which VTOP endpoint each call would have reached.
class _RecordingOutingRepository extends Fake
    implements OutingRemoteRepository {
  final List<String> calls = [];

  @override
  Future<Either<Failure, String>> submitGeneralOutingForm({
    required String registrationNumber,
    required String password,
    required String outPlace,
    required String purposeOfVisit,
    required String outingDate,
    required String outTime,
    required String inDate,
    required String inTime,
  }) async {
    calls.add('general');
    return const Right('general applied');
  }

  @override
  Future<Either<Failure, String>> submitVacationForm({
    required String registrationNumber,
    required String password,
    required String outPlace,
    required String purposeOfVisit,
    required String outingDate,
    required String outTime,
    required String inDate,
    required String inTime,
  }) async {
    calls.add('vacation');
    return const Right('vacation applied');
  }

  @override
  Future<Either<Failure, List<GeneralOutingReport>>> fetchVacationReports({
    required String registrationNumber,
    required String password,
  }) async {
    calls.add('vacation reports');
    await reportsGate?.future;
    return Left(Failure('No internet connection'));
  }

  /// When set, the vacation history waits for it before answering.
  Completer<void>? reportsGate;

  @override
  Future<Either<Failure, List<GeneralOutingReport>>> fetchGeneralOutingReports({
    required String registrationNumber,
    required String password,
  }) async {
    calls.add('general reports');
    return const Right([]);
  }

  /// What the next delete answers with.
  Either<Failure, String> deleteResult = const Right('deleted');

  /// When set, a delete waits for it before answering, the way a slow VTOP
  /// keeps one in flight.
  Completer<void>? deleteGate;

  @override
  Future<Either<Failure, String>> deleteGeneralOuting({
    required String registrationNumber,
    required String password,
    required String leaveId,
  }) async {
    calls.add('delete general $leaveId');
    return deleteResult;
  }

  @override
  Future<Either<Failure, String>> deleteVacation({
    required String registrationNumber,
    required String password,
    required String leaveId,
  }) async {
    calls.add('delete vacation $leaveId');
    await deleteGate?.future;
    return deleteResult;
  }
}

void main() {
  group('leave requests', () {
    late _RecordingOutingRepository repository;

    ProviderContainer harness() {
      repository = _RecordingOutingRepository();
      final deps = testDependencies(credentials: testCredentials());
      final container = ProviderContainer(
        overrides: [
          ...deps.overrides,
          outingRemoteRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> submit(ProviderContainer ref, LeaveKind kind) => ref
        .read(leaveSubmissionProvider(kind).notifier)
        .submit(
          outPlace: 'Chennai',
          purposeOfVisit: 'Home',
          outingDate: '20-Dec-2026',
          outTime: '09:00',
          inDate: '05-Jan-2027',
          inTime: '18:00',
        );

    // VTOP split general outing and vacation into two forms with their own
    // endpoints; a vacation sent to the general form would be refused as
    // longer than 15 days.
    test('a vacation goes to the vacation form', () async {
      final ref = harness();
      ref.listen(leaveSubmissionProvider(LeaveKind.vacation), (_, _) {});

      await submit(ref, LeaveKind.vacation);

      expect(repository.calls, ['vacation']);
      expect(
        ref.read(leaveSubmissionProvider(LeaveKind.vacation))?.value,
        'vacation applied',
      );
    });

    test('a general outing goes to the general form', () async {
      final ref = harness();
      ref.listen(leaveSubmissionProvider(LeaveKind.general), (_, _) {});

      await submit(ref, LeaveKind.general);

      expect(repository.calls, ['general']);
    });

    test('each tab only hears about its own request', () async {
      final ref = harness();
      ref.listen(leaveSubmissionProvider(LeaveKind.general), (_, _) {});
      ref.listen(leaveSubmissionProvider(LeaveKind.vacation), (_, _) {});

      await submit(ref, LeaveKind.vacation);

      expect(ref.read(leaveSubmissionProvider(LeaveKind.general)), isNull);
    });

    test('vacation history shows a failed fetch', () async {
      final ref = harness();
      ref.listen(vacationReportsViewModelProvider, (_, _) {});

      final synced = await ref
          .read(vacationReportsViewModelProvider.notifier)
          .fetchVacationReports();

      expect(synced, isFalse);
      expect(repository.calls, ['vacation reports']);
      expect(
        ref.read(vacationReportsViewModelProvider)?.error,
        'No internet connection',
      );
    });
  }, skip: objectBoxAvailable ? false : objectBoxMissingReason);

  group(
    'withdrawing a leave request',
    () {
      late _RecordingOutingRepository repository;

      ProviderContainer harness() {
        repository = _RecordingOutingRepository();
        final deps = testDependencies(credentials: testCredentials());
        final container = ProviderContainer(
          overrides: [
            ...deps.overrides,
            outingRemoteRepositoryProvider.overrideWithValue(repository),
          ],
        );
        addTearDown(container.dispose);
        return container;
      }

      test('a vacation is withdrawn at the vacation endpoint', () async {
        final ref = harness();
        ref.listen(leaveDeletionProvider(LeaveKind.vacation), (_, _) {});
        ref.listen(vacationReportsViewModelProvider, (_, _) {});

        final outcome = await ref
            .read(leaveDeletionProvider(LeaveKind.vacation).notifier)
            .delete(leaveId: 'L26105761074');

        expect(outcome.deleted, isTrue);
        expect(repository.calls, [
          'delete vacation L26105761074',
          'vacation reports',
        ]);
      });

      test('a general outing is withdrawn and its history refetched', () async {
        final ref = harness();
        ref.listen(leaveDeletionProvider(LeaveKind.general), (_, _) {});
        ref.listen(generalOutingReportsViewModelProvider, (_, _) {});

        await ref
            .read(leaveDeletionProvider(LeaveKind.general).notifier)
            .delete(leaveId: 'L1');

        expect(repository.calls, ['delete general L1', 'general reports']);
      });

      // The request tab treats anything on its own provider as a request just
      // applied: a success snackbar and a review prompt after a delete.
      test('the request tab does not hear about a delete', () async {
        final ref = harness();
        ref.listen(leaveSubmissionProvider(LeaveKind.general), (_, _) {});
        ref.listen(leaveDeletionProvider(LeaveKind.general), (_, _) {});
        ref.listen(generalOutingReportsViewModelProvider, (_, _) {});

        await ref
            .read(leaveDeletionProvider(LeaveKind.general).notifier)
            .delete(leaveId: 'L1');

        expect(ref.read(leaveSubmissionProvider(LeaveKind.general)), isNull);
      });

      // Closing the detail sheet mid-delete dropped the only listener, so the
      // provider was disposed before VTOP answered: setting its state threw
      // and the history never refetched, though the request was withdrawn.
      test('a delete outlives the sheet that started it', () async {
        final ref = harness();
        ref.listen(vacationReportsViewModelProvider, (_, _) {});
        repository.deleteGate = Completer<void>();
        final sheet = ref.listen(
          leaveDeletionProvider(LeaveKind.vacation),
          (_, _) {},
        );

        final deleting = ref
            .read(leaveDeletionProvider(LeaveKind.vacation).notifier)
            .delete(leaveId: 'L1');
        await Future<void>.delayed(Duration.zero);
        sheet.close();
        await Future<void>.delayed(Duration.zero);
        repository.deleteGate!.complete();

        expect((await deleting).deleted, isTrue);
        expect(repository.calls, ['delete vacation L1', 'vacation reports']);
      });

      // Settling before the refetch brought the delete button back while the
      // first delete was still waiting to close the sheet, so a second
      // confirmation could open and be the one that got closed.
      test('stays deleting until the history has refetched', () async {
        final ref = harness();
        ref.listen(vacationReportsViewModelProvider, (_, _) {});
        ref.listen(leaveDeletionProvider(LeaveKind.vacation), (_, _) {});
        repository.reportsGate = Completer<void>();

        final deleting = ref
            .read(leaveDeletionProvider(LeaveKind.vacation).notifier)
            .delete(leaveId: 'L1');
        await Future<void>.delayed(Duration.zero);

        expect(repository.calls, ['delete vacation L1', 'vacation reports']);
        expect(
          ref.read(leaveDeletionProvider(LeaveKind.vacation))?.isLoading,
          isTrue,
        );

        repository.reportsGate!.complete();
        await deleting;
        expect(
          ref.read(leaveDeletionProvider(LeaveKind.vacation))?.value,
          'deleted',
        );
      });

      test(
        'a refused delete reports why and leaves the history alone',
        () async {
          final ref = harness();
          ref.listen(leaveDeletionProvider(LeaveKind.vacation), (_, _) {});
          repository.deleteResult = Left(
            Failure('VTOP did not accept the request.'),
          );

          final outcome = await ref
              .read(leaveDeletionProvider(LeaveKind.vacation).notifier)
              .delete(leaveId: 'L1');

          expect(outcome, (
            deleted: false,
            message: 'VTOP did not accept the request.',
          ));
          expect(repository.calls, ['delete vacation L1']);
          expect(
            ref.read(leaveDeletionProvider(LeaveKind.vacation))?.error,
            'VTOP did not accept the request.',
          );
        },
      );
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

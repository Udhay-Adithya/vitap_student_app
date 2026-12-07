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
    return Left(Failure('No internet connection'));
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
}

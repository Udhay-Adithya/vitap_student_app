import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/features/home/model/weekend_outing_report.dart';
import 'package:vit_ap_student_app/features/home/repository/outing_remote_repository.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/outing/weekend_outing_detail_bottom_sheet.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_reports_viewmodel.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_submission_viewmodel.dart';

import '../../../helpers/object_box_test_store.dart';
import '../../../helpers/provider_harness.dart';

WeekendOutingReport outing({required bool canDelete}) => WeekendOutingReport(
  serial: '1',
  registrationNumber: '23BCE0001',
  hostelBlock: 'MH-1',
  roomNumber: '101',
  placeOfVisit: 'Vijayawada',
  purposeOfVisit: 'Shopping',
  time: '9:30 AM- 3:30PM',
  date: DateTime(2026, 12, 13),
  bookingId: 'W26107149887',
  status: 'Waiting for Approval',
  canDownload: false,
  canDelete: canDelete,
);

/// Records which VTOP endpoint each call would have reached.
class _RecordingRepository extends Fake implements OutingRemoteRepository {
  final List<String> calls = [];

  /// What the next delete answers with.
  Either<Failure, String> deleteResult = const Right(
    'Outing request deleted successfully.',
  );

  /// When set, a delete waits for it before answering.
  Completer<void>? deleteGate;

  @override
  Future<Either<Failure, String>> deleteWeekendOuting({
    required String registrationNumber,
    required String password,
    required String bookingId,
  }) async {
    calls.add('delete weekend $bookingId');
    await deleteGate?.future;
    return deleteResult;
  }

  @override
  Future<Either<Failure, List<WeekendOutingReport>>> fetchWeekendOutingReports({
    required String registrationNumber,
    required String password,
  }) async {
    calls.add('weekend reports');
    await reportsGate?.future;
    return const Right([]);
  }

  /// When set, the weekend history waits for it before answering.
  Completer<void>? reportsGate;
}

void main() {
  group(
    'withdrawing a weekend outing',
    () {
      late _RecordingRepository repository;

      ProviderContainer harness() {
        repository = _RecordingRepository();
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

      test('is withdrawn by booking id and its history refetched', () async {
        final ref = harness();
        ref.listen(weekendOutingDeletionProvider, (_, _) {});
        ref.listen(weekendOutingReportsViewModelProvider, (_, _) {});

        final outcome = await ref
            .read(weekendOutingDeletionProvider.notifier)
            .delete(bookingId: 'W26107149887');

        expect(outcome.deleted, isTrue);
        expect(repository.calls, [
          'delete weekend W26107149887',
          'weekend reports',
        ]);
      });

      // The weekend tab treats anything on the submission provider as an
      // outing just applied, with a success snackbar and a review prompt.
      test('the weekend tab does not hear about a delete', () async {
        final ref = harness();
        ref.listen(weekendOutingSubmissionProvider, (_, _) {});
        ref.listen(weekendOutingDeletionProvider, (_, _) {});
        ref.listen(weekendOutingReportsViewModelProvider, (_, _) {});

        await ref
            .read(weekendOutingDeletionProvider.notifier)
            .delete(bookingId: 'W1');

        expect(ref.read(weekendOutingSubmissionProvider), isNull);
      });

      test('a delete outlives the sheet that started it', () async {
        final ref = harness();
        ref.listen(weekendOutingReportsViewModelProvider, (_, _) {});
        repository.deleteGate = Completer<void>();
        final sheet = ref.listen(weekendOutingDeletionProvider, (_, _) {});

        final deleting = ref
            .read(weekendOutingDeletionProvider.notifier)
            .delete(bookingId: 'W1');
        await Future<void>.delayed(Duration.zero);
        sheet.close();
        await Future<void>.delayed(Duration.zero);
        repository.deleteGate!.complete();

        expect((await deleting).deleted, isTrue);
        expect(repository.calls, ['delete weekend W1', 'weekend reports']);
      });

      // Settling before the refetch brought the delete button back while the
      // first delete was still waiting to close the sheet.
      test('stays deleting until the history has refetched', () async {
        final ref = harness();
        ref.listen(weekendOutingReportsViewModelProvider, (_, _) {});
        ref.listen(weekendOutingDeletionProvider, (_, _) {});
        repository.reportsGate = Completer<void>();

        final deleting = ref
            .read(weekendOutingDeletionProvider.notifier)
            .delete(bookingId: 'W1');
        await Future<void>.delayed(Duration.zero);

        expect(repository.calls, ['delete weekend W1', 'weekend reports']);
        expect(ref.read(weekendOutingDeletionProvider)?.isLoading, isTrue);

        repository.reportsGate!.complete();
        await deleting;
        expect(
          ref.read(weekendOutingDeletionProvider)?.value,
          'Outing request deleted successfully.',
        );
      });

      test(
        'a refused delete reports why and leaves the history alone',
        () async {
          final ref = harness();
          ref.listen(weekendOutingDeletionProvider, (_, _) {});
          repository.deleteResult = Left(
            Failure('VTOP did not accept the request.'),
          );

          final outcome = await ref
              .read(weekendOutingDeletionProvider.notifier)
              .delete(bookingId: 'W1');

          expect(outcome, (
            deleted: false,
            message: 'VTOP did not accept the request.',
          ));
          expect(repository.calls, ['delete weekend W1']);
          expect(
            ref.read(weekendOutingDeletionProvider)?.error,
            'VTOP did not accept the request.',
          );
        },
      );
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );

  group(
    'weekend detail sheet',
    () {
      late _RecordingRepository repository;

      Future<void> open(WidgetTester tester, WeekendOutingReport outing) async {
        repository = _RecordingRepository();
        final deps = testDependencies(credentials: testCredentials());
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...deps.overrides,
              outingRemoteRepositoryProvider.overrideWithValue(repository),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showWeekendOutingDetailBottomSheet(outing, context),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
      }

      // VTOP stops offering delete once the warden acts; a button there would
      // only lead to a refusal.
      testWidgets('offers no delete when VTOP does not', (tester) async {
        await open(tester, outing(canDelete: false));

        expect(find.text('Delete request'), findsNothing);
      });

      testWidgets('deletes only after the student confirms', (tester) async {
        await open(tester, outing(canDelete: true));

        await tester.ensureVisible(find.text('Delete request'));
        await tester.tap(find.text('Delete request'));
        await tester.pumpAndSettle();
        expect(find.text('Delete this request?'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(repository.calls, isEmpty);

        await tester.tap(find.text('Delete request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(repository.calls.first, 'delete weekend W26107149887');
        expect(find.text('Delete request'), findsNothing, reason: 'closed');
      });

      // Reading the sheet's ref after the delete threw once the student had
      // closed the sheet, since the ref went with it.
      testWidgets('closing the sheet mid-delete is not an error', (
        tester,
      ) async {
        await open(tester, outing(canDelete: true));
        repository.deleteGate = Completer<void>();

        await tester.ensureVisible(find.text('Delete request'));
        await tester.tap(find.text('Delete request'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        // The spinner never settles while the delete is held open.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        Navigator.of(tester.element(find.text('Deleting...'))).pop();
        await tester.pumpAndSettle();
        repository.deleteGate!.complete();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(repository.calls, [
          'delete weekend W26107149887',
          'weekend reports',
        ]);
      });
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

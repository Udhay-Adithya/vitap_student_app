import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/features/home/model/general_outing_report.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/repository/outing_remote_repository.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/outing/general_outing_detail_bottom_sheet.dart';

import '../../../helpers/object_box_test_store.dart';
import '../../../helpers/provider_harness.dart';

GeneralOutingReport request({required bool canDelete}) => GeneralOutingReport(
  serial: '1',
  registrationNumber: '23BCE0001',
  placeOfVisit: 'Guntur',
  purposeOfVisit: 'Home',
  fromDate: '2027-01-16 00:00:00.0',
  fromTime: '10:00 AM',
  toDate: '2027-01-18 00:00:00.0',
  toTime: '06:00 PM',
  status: "Waiting for Mentor's Approval",
  canDownload: false,
  leaveId: canDelete ? 'L26105761074' : '',
  canDelete: canDelete,
);

class _DeletingRepository extends Fake implements OutingRemoteRepository {
  final List<String> deleted = [];

  @override
  Future<Either<Failure, String>> deleteVacation({
    required String registrationNumber,
    required String password,
    required String leaveId,
  }) async {
    deleted.add(leaveId);
    return const Right('Vacation request deleted successfully.');
  }

  @override
  Future<Either<Failure, List<GeneralOutingReport>>> fetchVacationReports({
    required String registrationNumber,
    required String password,
  }) async => const Right([]);
}

void main() {
  group('leave detail sheet', () {
    late _DeletingRepository repository;

    Future<void> open(WidgetTester tester, GeneralOutingReport outing) async {
      repository = _DeletingRepository();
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
                  onPressed: () => showGeneralOutingDetailBottomSheet(
                    outing,
                    context,
                    kind: LeaveKind.vacation,
                  ),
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

    testWidgets('names the kind of request it shows', (tester) async {
      await open(tester, request(canDelete: false));

      expect(find.text('Vacation'), findsOneWidget);
      expect(find.text('General Outing'), findsNothing);
    });

    // VTOP stops offering delete once the mentor acts; a button there would
    // only lead to a refusal.
    testWidgets('offers no delete when VTOP does not', (tester) async {
      await open(tester, request(canDelete: false));

      expect(find.text('Delete request'), findsNothing);
    });

    testWidgets('deletes only after the student confirms', (tester) async {
      await open(tester, request(canDelete: true));

      await tester.ensureVisible(find.text('Delete request'));
      await tester.tap(find.text('Delete request'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this request?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.deleted, isEmpty);

      await tester.tap(find.text('Delete request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(repository.deleted, ['L26105761074']);
      expect(find.text('Delete request'), findsNothing, reason: 'closed');
    });
  }, skip: objectBoxAvailable ? false : objectBoxMissingReason);
}

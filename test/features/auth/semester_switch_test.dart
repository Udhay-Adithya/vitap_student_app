import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_local_repository.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_remote_repository.dart';
import 'package:vit_ap_student_app/features/auth/viewmodel/semester_viewmodel.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

import '../../helpers/object_box_test_store.dart';
import '../../helpers/provider_harness.dart';

class _FakeAuthRepository extends Fake implements AuthRemoteRepository {
  int fetchCalls = 0;

  @override
  Future<Either<Failure, List<SemesterInfo>>> fetchSemesters({
    required String registrationNumber,
    required String password,
  }) async {
    fetchCalls++;
    return const Right([
      SemesterInfo(id: 'REMOTE', name: 'Winter Semester 2026-27'),
    ]);
  }
}

void main() {
  group(
    'SemesterViewModel switching',
    () {
      late TestDependencies deps;
      late _FakeAuthRepository remote;

      ProviderContainer harness() {
        deps = testDependencies(credentials: testCredentials(semSubId: 'OLD'));
        remote = _FakeAuthRepository();
        final container = ProviderContainer(
          overrides: [
            ...deps.overrides,
            authRemoteRepositoryProvider.overrideWithValue(remote),
          ],
        );
        addTearDown(container.dispose);
        // Auto-disposed: without a listener the notifier is torn down between
        // reads and its state reads back as null. The sheet being open is
        // exactly this subscription.
        container.listen(semesterViewModelProvider, (_, _) {});
        return container;
      }

      /// The switch has to write the saved credentials, because that is where
      /// every page's refresh reads the semester from. Writing only the local
      /// semester cache would leave the rest of the app on the old semester.
      test(
        'selecting a semester stores its id in the saved credentials',
        () async {
          final ref = harness();

          await ref
              .read(semesterViewModelProvider.notifier)
              .selectForSwitch(
                const SemesterInfo(id: 'NEW', name: 'Fall Semester 2026-27'),
              );

          expect(deps.secureStorage.saved?.semSubId, 'NEW');
          expect(deps.secureStorage.saved?.registrationNumber, '23BCE0001');
        },
      );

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

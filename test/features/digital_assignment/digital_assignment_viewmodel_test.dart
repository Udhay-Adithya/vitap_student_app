import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/core/models/user.dart';
import 'package:vit_ap_student_app/core/models/user_preferences.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/providers/user_preferences_notifier.dart';
import 'package:vit_ap_student_app/core/services/notification_service.dart';
import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/repository/digital_assignment_remote_repository.dart';
import 'package:vit_ap_student_app/features/digital_assignment/viewmodel/digital_assignment_viewmodel.dart';

import '../../helpers/object_box_test_store.dart';
import '../../helpers/provider_harness.dart';

class _AssignmentRepository extends Fake
    implements DigitalAssignmentRemoteRepository {
  @override
  Future<Either<Failure, List<DigitalAssignment>>> fetchDigitalAssignments({
    required String registrationNumber,
    required String password,
    required String semSubId,
  }) async => Right([
    DigitalAssignment(
      serialNumber: '1',
      classId: 'class-1',
      courseCode: 'CSE1001',
      courseTitle: 'Programming',
      courseType: 'TH',
      faculty: 'Faculty',
      details: [
        AssignmentDetail(
          serialNumber: '1',
          assignmentTitle: 'Lab report',
          maxAssignmentMark: '10',
          assignmentWeightageMark: '10',
          dueDate: '22-Jul-2026',
          canQpDownload: false,
          qpDownloadUrl: '',
          submissionStatus: '',
          canUpdate: false,
          mcode: 'DA-1',
          canDaDownload: false,
          daDownloadUrl: '',
        ),
      ],
    ),
  ]);
}

class _RecordingNotificationService extends Fake
    implements NotificationService {
  final List<List<DigitalAssignment>> scheduled = [];

  @override
  Future<void> cancelAllNotifications() async {}

  @override
  Future<void> scheduleDigitalAssignmentNotifications({
    required List<DigitalAssignment> assignments,
  }) async {
    scheduled.add(assignments);
  }

  @override
  Future<void> scheduleTimetableNotifications({
    required User user,
    required UserPreferences prefs,
  }) async {}

  @override
  Future<void> scheduleExamNotifications({
    required User user,
    required UserPreferences prefs,
  }) async {}
}

void main() {
  test(
    'schedules reminders from a successful refresh only when enabled',
    () async {
      final deps = testDependencies(credentials: testCredentials());
      final notifications = _RecordingNotificationService();
      final container = ProviderContainer(
        overrides: [
          ...deps.overrides,
          digitalAssignmentRemoteRepositoryProvider.overrideWithValue(
            _AssignmentRepository(),
          ),
          notificationServiceProvider.overrideWithValue(notifications),
        ],
      );
      addTearDown(container.dispose);
      container.listen(digitalAssignmentViewModelProvider, (_, _) {});
      await container
          .read(currentUserProvider.notifier)
          .loginUser(newUser(), testCredentials());

      final notifier = container.read(
        digitalAssignmentViewModelProvider.notifier,
      );
      await notifier.refreshDigitalAssignments();
      expect(notifications.scheduled, isEmpty);

      await container
          .read(userPreferencesProvider.notifier)
          .updatePreferences(
            container
                .read(userPreferencesProvider)
                .copyWith(isDigitalAssignmentNotificationEnabled: true),
          );
      final storedPreferences = deps.store.store
          .box<UserPreferences>()
          .query()
          .build()
          .findFirst();
      expect(
        storedPreferences?.isDigitalAssignmentNotificationEnabled,
        isTrue,
      );
      await notifier.refreshDigitalAssignments();

      expect(notifications.scheduled, hasLength(1));
      expect(notifications.scheduled.single.single.courseCode, 'CSE1001');
    },
    skip: objectBoxAvailable ? false : objectBoxMissingReason,
  );
}

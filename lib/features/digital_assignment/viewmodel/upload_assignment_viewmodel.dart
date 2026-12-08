import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vit_ap_student_app/core/models/credentials.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/core/services/notification_service.dart';
import 'package:vit_ap_student_app/features/digital_assignment/repository/digital_assignment_remote_repository.dart';

part 'upload_assignment_viewmodel.g.dart';

@riverpod
class UploadAssignmentViewModel extends _$UploadAssignmentViewModel {
  late DigitalAssignmentRemoteRepository _repository;
  String? _pendingClassId;
  String? _pendingMcode;

  @override
  AsyncValue<String>? build() {
    _repository = ref.watch(digitalAssignmentRemoteRepositoryProvider);
    return null;
  }

  Future<void> uploadAssignment({
    required String classId,
    required String mode,
    required String fileName,
    required List<int> fileBytes,
  }) async {
    state = const AsyncValue.loading();
    _pendingClassId = classId;
    _pendingMcode = mode;
    final userNotifier = ref.read(currentUserProvider.notifier);
    final Credentials? credentials = await userNotifier.getSavedCredentials();
    if (credentials == null) {
      state = AsyncValue.error(
        'User not found. Please Logout and Login.',
        StackTrace.current,
      );
      return;
    }

    final res = await _repository.uploadDigitalAssignment(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      semSubId: credentials.semSubId,
      classId: classId,
      mode: mode,
      fileName: fileName,
      fileBytes: fileBytes,
    );

    if (res case Left(value: final failure)) {
      state = AsyncValue.error(failure.message, StackTrace.current);
    } else if (res case Right(value: final result)) {
      state = AsyncValue.data(result);
      await _cancelSubmittedAssignmentReminder();
    }
  }

  Future<void> submitOtp({required String otpEmail}) async {
    state = const AsyncValue.loading();
    final userNotifier = ref.read(currentUserProvider.notifier);
    final Credentials? credentials = await userNotifier.getSavedCredentials();
    if (credentials == null) {
      state = AsyncValue.error(
        'User not found. Please Logout and Login.',
        StackTrace.current,
      );
      return;
    }

    final res = await _repository.uploadDigitalAssignmentWithOtp(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      semSubId: credentials.semSubId,
      otpEmail: otpEmail,
    );

    if (res case Left(value: final failure)) {
      state = AsyncValue.error(failure.message, StackTrace.current);
    } else if (res case Right(value: final result)) {
      state = AsyncValue.data(result);
      await _cancelSubmittedAssignmentReminder();
    }
  }

  Future<void> _cancelSubmittedAssignmentReminder() async {
    final String? classId = _pendingClassId;
    final String? mcode = _pendingMcode;
    if (classId == null || mcode == null) return;

    try {
      await ref
          .read(notificationServiceProvider)
          .cancelDigitalAssignmentRemindersFor(classId: classId, mcode: mcode);
    } catch (error, stackTrace) {
      debugPrint('Failed to cancel submitted assignment reminder: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: 'cancelSubmittedAssignmentReminder',
      );
      ref
          .read(analyticsServiceProvider)
          .logError(
            'notification_error',
            error,
            location: 'cancelSubmittedAssignmentReminder',
          );
    }
  }
}

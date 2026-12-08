import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vit_ap_student_app/core/models/credentials.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/providers/session_generation.dart';
import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/repository/digital_assignment_remote_repository.dart';

part 'digital_assignment_viewmodel.g.dart';

@riverpod
class DigitalAssignmentViewModel extends _$DigitalAssignmentViewModel {
  late DigitalAssignmentRemoteRepository _repository;

  /// Distinguishes this refresh from one started after it. A slower, older
  /// fetch must not clear state a newer one has already written.
  int _requests = 0;

  @override
  AsyncValue<List<DigitalAssignment>>? build() {
    _repository = ref.watch(digitalAssignmentRemoteRepositoryProvider);

    // Assignments are not part of the stored user graph, so a semester switch
    // has to reload them. Watching the generation also keeps the page from
    // showing the previous semester's list until someone taps refresh.
    ref.listen(sessionGenerationProvider, (previous, next) {
      if (previous == next) return;
      if (ref.read(currentUserProvider) == null) {
        state = null;
        return;
      }
      state = null;
      unawaited(refreshDigitalAssignments());
    });

    return null;
  }

  Future<void> refreshDigitalAssignments({bool silentRefresh = false}) async {
    final request = ++_requests;
    final generation = ref.read(sessionGenerationProvider);
    if (!silentRefresh) {
      state = const AsyncValue.loading();
    }

    final userNotifier = ref.read(currentUserProvider.notifier);
    final Credentials? credentials = await userNotifier.getSavedCredentials();
    if (credentials == null) {
      if (request == _requests) {
        state = AsyncValue.error(
          'User not found. Please Logout and Login.',
          StackTrace.current,
        );
      }
      return;
    }

    final res = await _repository.fetchDigitalAssignments(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      semSubId: credentials.semSubId,
    );

    // A switch changed the semester while this was fetching. The result
    // belongs to the previous semester and must not replace the new list.
    if (!isCurrentSessionGeneration(
      generation,
      ref.read(sessionGenerationProvider),
    )) {
      if (request == _requests) state = null;
      return;
    }

    // A newer refresh has taken over, so this result is already out of date.
    if (request != _requests) return;

    if (res case Left(value: final failure)) {
      state = AsyncValue.error(failure.message, StackTrace.current);
    } else if (res case Right(value: final assignments)) {
      state = AsyncValue.data(assignments);
    }
  }
}

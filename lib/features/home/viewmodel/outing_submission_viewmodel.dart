import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/features/home/model/delete_outcome.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/repository/outing_remote_repository.dart';
import 'package:vit_ap_student_app/features/home/viewmodel/outing_reports_viewmodel.dart';

part 'outing_submission_viewmodel.g.dart';

/// Applies for a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.
@riverpod
class LeaveSubmission extends _$LeaveSubmission {
  late OutingRemoteRepository _outingRemoteRepository;

  @override
  AsyncValue<String>? build(LeaveKind kind) {
    _outingRemoteRepository = ref.watch(outingRemoteRepositoryProvider);
    return null;
  }

  Future<void> submit({
    required String outPlace,
    required String purposeOfVisit,
    required String outingDate,
    required String outTime,
    required String inDate,
    required String inTime,
  }) async {
    state = const AsyncValue.loading();

    final credentials = await ref
        .read(currentUserProvider.notifier)
        .getSavedCredentials();

    if (credentials == null) {
      state = AsyncValue.error(
        'User credentials not found. Please login again.',
        StackTrace.current,
      );
      return;
    }

    final res = switch (kind) {
      LeaveKind.general =>
        await _outingRemoteRepository.submitGeneralOutingForm(
          registrationNumber: credentials.registrationNumber,
          password: credentials.password,
          outPlace: outPlace,
          purposeOfVisit: purposeOfVisit,
          outingDate: outingDate,
          outTime: outTime,
          inDate: inDate,
          inTime: inTime,
        ),
      LeaveKind.vacation => await _outingRemoteRepository.submitVacationForm(
        registrationNumber: credentials.registrationNumber,
        password: credentials.password,
        outPlace: outPlace,
        purposeOfVisit: purposeOfVisit,
        outingDate: outingDate,
        outTime: outTime,
        inDate: inDate,
        inTime: inTime,
      ),
    };

    state = switch (res) {
      Left(value: final failure) => AsyncValue.error(
        failure.message,
        StackTrace.current,
      ),
      Right(value: final response) => AsyncValue.data(response),
    };
  }
}

/// Withdraws a general outing or vacation request VTOP still lets go of.
///
/// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
/// under the history page and treat any result there as a request just
/// applied, with a success snackbar and a review prompt.
@riverpod
class LeaveDeletion extends _$LeaveDeletion {
  late OutingRemoteRepository _outingRemoteRepository;

  @override
  AsyncValue<String>? build(LeaveKind kind) {
    _outingRemoteRepository = ref.watch(outingRemoteRepositoryProvider);
    return null;
  }

  /// Reports whether VTOP let go of the request, and once it has, asks the
  /// history to refetch first so the row disappears.
  ///
  /// Holds the provider alive until it is done. The detail sheet is its only
  /// listener, and a student who closes the sheet mid-delete would otherwise
  /// dispose it before VTOP answers, losing the refetch of a request that was
  /// already withdrawn.
  ///
  /// The outcome carries its own message because the sheet may be gone by
  /// the time this returns, and its ref with it.
  Future<DeleteOutcome> delete({required String leaveId}) async {
    final keepAlive = ref.keepAlive();
    try {
      return _outcomeOf(await _delete(leaveId), state);
    } finally {
      keepAlive.close();
    }
  }

  Future<bool> _delete(String leaveId) async {
    state = const AsyncValue.loading();

    final credentials = await ref
        .read(currentUserProvider.notifier)
        .getSavedCredentials();

    if (credentials == null) {
      state = AsyncValue.error(
        'User credentials not found. Please login again.',
        StackTrace.current,
      );
      return false;
    }

    final res = switch (kind) {
      LeaveKind.general => await _outingRemoteRepository.deleteGeneralOuting(
        registrationNumber: credentials.registrationNumber,
        password: credentials.password,
        leaveId: leaveId,
      ),
      LeaveKind.vacation => await _outingRemoteRepository.deleteVacation(
        registrationNumber: credentials.registrationNumber,
        password: credentials.password,
        leaveId: leaveId,
      ),
    };

    switch (res) {
      case Left(value: final failure):
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      case Right(value: final response):
        // Stay loading through the refetch: the sheet's delete button comes
        // back the moment this settles, and the first delete's handler still
        // has to close the sheet once the refetch is done.
        await switch (kind) {
          LeaveKind.general =>
            ref
                .read(generalOutingReportsViewModelProvider.notifier)
                .fetchGeneralOutingReports(silentRefresh: true),
          LeaveKind.vacation =>
            ref
                .read(vacationReportsViewModelProvider.notifier)
                .fetchVacationReports(silentRefresh: true),
        };
        state = AsyncValue.data(response);
        return true;
    }
  }
}

@riverpod
class WeekendOutingSubmission extends _$WeekendOutingSubmission {
  late OutingRemoteRepository _outingRemoteRepository;

  @override
  AsyncValue<String>? build() {
    _outingRemoteRepository = ref.watch(outingRemoteRepositoryProvider);
    return null;
  }

  Future<void> submitWeekendOuting({
    required String outPlace,
    required String purposeOfVisit,
    required String outingDate,
    required String outTime,
    required String contactNumber,
  }) async {
    state = const AsyncValue.loading();

    final credentials = await ref
        .read(currentUserProvider.notifier)
        .getSavedCredentials();

    if (credentials == null) {
      state = AsyncValue.error(
        'User credentials not found. Please login again.',
        StackTrace.current,
      );
      return;
    }

    final res = await _outingRemoteRepository.submitWeekendOutingForm(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      outPlace: outPlace,
      purposeOfVisit: purposeOfVisit,
      outingDate: outingDate,
      outTime: outTime,
      contactNumber: contactNumber,
    );

    state = switch (res) {
      Left(value: final failure) => AsyncValue.error(
        failure.message,
        StackTrace.current,
      ),
      Right(value: final response) => AsyncValue.data(response),
    };
  }
}

/// Withdraws a weekend outing VTOP still lets go of.
///
/// Kept apart from [WeekendOutingSubmission] for the same reason
/// [LeaveDeletion] is kept apart from [LeaveSubmission]: the weekend tab
/// treats any result there as an outing just applied.
@riverpod
class WeekendOutingDeletion extends _$WeekendOutingDeletion {
  late OutingRemoteRepository _outingRemoteRepository;

  @override
  AsyncValue<String>? build() {
    _outingRemoteRepository = ref.watch(outingRemoteRepositoryProvider);
    return null;
  }

  /// Reports whether VTOP let go of the request, refetching the history first
  /// once it has. Holds the provider alive until then and carries its own
  /// message, as [LeaveDeletion.delete] does.
  Future<DeleteOutcome> delete({required String bookingId}) async {
    final keepAlive = ref.keepAlive();
    try {
      return _outcomeOf(await _delete(bookingId), state);
    } finally {
      keepAlive.close();
    }
  }

  Future<bool> _delete(String bookingId) async {
    state = const AsyncValue.loading();

    final credentials = await ref
        .read(currentUserProvider.notifier)
        .getSavedCredentials();

    if (credentials == null) {
      state = AsyncValue.error(
        'User credentials not found. Please login again.',
        StackTrace.current,
      );
      return false;
    }

    final res = await _outingRemoteRepository.deleteWeekendOuting(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      bookingId: bookingId,
    );

    switch (res) {
      case Left(value: final failure):
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      case Right(value: final response):
        // Stays loading through the refetch, as in [LeaveDeletion].
        await ref
            .read(weekendOutingReportsViewModelProvider.notifier)
            .fetchWeekendOutingReports(silentRefresh: true);
        state = AsyncValue.data(response);
        return true;
    }
  }
}

DeleteOutcome _outcomeOf(bool deleted, AsyncValue<String>? state) => (
  deleted: deleted,
  message: deleted
      ? state?.value ?? 'Request deleted.'
      : state?.error?.toString() ?? 'Could not delete the request.',
);

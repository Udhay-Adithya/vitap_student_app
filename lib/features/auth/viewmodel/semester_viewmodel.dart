import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/providers/session_generation.dart';
import 'package:vit_ap_student_app/core/providers/session_write_lock.dart';
import 'package:vit_ap_student_app/features/account/repository/account_remote_repository.dart';
import 'package:vit_ap_student_app/features/auth/model/semester_switch.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_local_repository.dart';
import 'package:vit_ap_student_app/features/auth/repository/auth_remote_repository.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

part 'semester_viewmodel.g.dart';

@riverpod
class SemesterViewModel extends _$SemesterViewModel {
  late AuthRemoteRepository _authRemoteRepository;
  late AuthLocalRepository _authLocalRepository;
  late AccountRemoteRepository _accountRemoteRepository;

  @override
  AsyncValue<List<SemesterInfo>>? build() {
    _authRemoteRepository = ref.watch(authRemoteRepositoryProvider);
    _authLocalRepository = ref.watch(authLocalRepositoryProvider);
    _accountRemoteRepository = ref.watch(accountRemoteRepositoryProvider);
    return null;
  }

  Future<void> fetchSemesters({
    required String registrationNumber,
    required String password,
    bool needsUpdate = false,
  }) async {
    state = const AsyncValue.loading();

    // No connectivity probe up front: offline shows up as the remote fetch
    // failing, which keeps the cache on screen below.
    final hasCachedData = _authLocalRepository.hasCachedSemesters();

    if (hasCachedData) {
      // Return cached data immediately
      final cachedResult = await _authLocalRepository.getSemesters();
      switch (cachedResult) {
        case Left(value: final _):
          // If cache fails, continue to fetch from remote
          break;
        case Right(value: final r):
          state = AsyncValue.data(r);
      }

      // Fetch fresh data in the background and update silently when needed
      if (needsUpdate) {
        final remoteRes = await _authRemoteRepository.fetchSemesters(
          registrationNumber: registrationNumber,
          password: password,
        );
        switch (remoteRes) {
          case Left(value: final _):
            // Silent failure - keep showing cached data
            break;
          case Right(value: final r):
            // Update cache
            await _authLocalRepository.saveSemesters(r);
            // Update state with fresh data
            state = AsyncValue.data(r);
        }
      }
    } else {
      // No cached data, fetch from remote
      final remoteRes = await _authRemoteRepository.fetchSemesters(
        registrationNumber: registrationNumber,
        password: password,
      );

      switch (remoteRes) {
        case Left(value: final l):
          state = AsyncValue.error(l.message, StackTrace.current);
        case Right(value: final r):
          // Save to cache
          await _authLocalRepository.saveSemesters(r);
          state = AsyncValue.data(r);
      }
    }
  }

  /// Get selected semester from cache
  Future<SemesterInfo?> getSelectedSemester() async {
    final result = await _authLocalRepository.getSelectedSemester();
    return result.fold((l) => null, (r) => r);
  }

  /// Set selected semester in cache
  Future<void> setSelectedSemester(String semesterId) async {
    await _authLocalRepository.setSelectedSemester(semesterId);
  }

  /// Loads the list for the app bar picker and returns the saved semester id.
  ///
  /// Stored semesters are used as they are. VTOP is contacted only when none
  /// are stored or [refresh] asks for it, and both come from an explicit tap.
  Future<String?> loadForSwitch({bool refresh = false}) async {
    // The sheet is this notifier's only listener on most pages. Closing it
    // mid-fetch would dispose the notifier before the result is assigned.
    final link = ref.keepAlive();
    try {
      return await _loadForSwitch(refresh: refresh);
    } finally {
      link.close();
    }
  }

  Future<String?> _loadForSwitch({required bool refresh}) async {
    final credentials = await ref
        .read(currentUserProvider.notifier)
        .getSavedCredentials();
    if (credentials == null) {
      state = AsyncValue.error(
        'User not found. Please Logout and Login.',
        StackTrace.current,
      );
      return null;
    }

    await fetchSemesters(
      registrationNumber: credentials.registrationNumber,
      password: credentials.password,
      needsUpdate: refresh,
    );
    return credentials.semSubId;
  }

  /// Switches the whole stored user graph to [semester].
  ///
  /// The fetch covers every relation the app keeps for a semester, so the new
  /// graph is saved in one commit and each page picks it up from
  /// [currentUserProvider]. Nothing is written when the fetch fails or its OTP
  /// is dismissed. The notifier is pinned for the duration so closing the
  /// sheet (or the button) cannot tear it down mid-switch.
  Future<SemesterSwitchOutcome> selectForSwitch(SemesterInfo semester) async {
    final link = ref.keepAlive();
    final userNotifier = ref.read(currentUserProvider.notifier);
    final accountRepository = _accountRemoteRepository;
    final localRepository = _authLocalRepository;
    // The session this switch belongs to. Logout, another account or a newer
    // switch advances it, and this result must then be dropped.
    final startedAt = ref.read(sessionGenerationProvider);
    final writeLock = ref.read(sessionWriteLockProvider);

    try {
      final credentials = await userNotifier.getSavedCredentials();
      if (credentials == null) {
        return const SemesterSwitchFailed(
          'User not found. Please Logout and Login.',
        );
      }

      final outcome = await switchSemester(
        semester: semester,
        credentials: credentials,
        isCurrent: () => isCurrentSessionGeneration(
          startedAt,
          ref.read(sessionGenerationProvider),
        ),
        exclusive: writeLock.run,
        fetch: (semSubId) => accountRepository.syncUser(
          registrationNumber: credentials.registrationNumber,
          password: credentials.password,
          semSubId: semSubId,
        ),
        commit: (newCredentials, user) async {
          await userNotifier.updateSavedCredentials(
            newCredentials: newCredentials,
          );

          final selected = await localRepository.setSelectedSemester(
            newCredentials.semSubId,
          );
          if (selected case Left(value: final failure)) {
            throw StateError(failure.message);
          }

          await userNotifier.updateUser(user);

          // Still inside the exclusive section: a second switch queued behind
          // this one must see the new generation and drop its stale result.
          ref.read(sessionGenerationProvider.notifier).advance();
        },
        rollback: (previous) async {
          await userNotifier.updateSavedCredentials(newCredentials: previous);

          final restored = await localRepository.setSelectedSemester(
            previous.semSubId,
          );
          if (restored case Left(value: final failure)) {
            throw StateError(failure.message);
          }
        },
      );

      return outcome;
    } finally {
      link.close();
    }
  }

  /// Fetch semesters for login - only validates credentials and returns data
  /// Does not use cache, does not update state - used only during login
  Future<void> fetchSemestersForLogin({
    required String registrationNumber,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    final remoteRes = await _authRemoteRepository.fetchSemesters(
      registrationNumber: registrationNumber,
      password: password,
    );

    switch (remoteRes) {
      case Left(value: final l):
        state = AsyncValue.error(l.message, StackTrace.current);
      case Right(value: final r):
        // Save to cache
        await _authLocalRepository.saveSemesters(r);
        state = AsyncValue.data(r);
    }
  }
}

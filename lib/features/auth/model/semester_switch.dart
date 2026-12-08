import 'package:fpdart/fpdart.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/core/models/credentials.dart';
import 'package:vit_ap_student_app/core/models/user.dart';
import 'package:vit_ap_student_app/src/rust/api/vtop/types/semester.dart';

/// What happened when a student picked a semester to switch to.
sealed class SemesterSwitchOutcome {
  const SemesterSwitchOutcome();
}

/// The picked semester is the one already in use, so nothing was fetched,
/// written or replaced.
final class SemesterSwitchUnchanged extends SemesterSwitchOutcome {
  const SemesterSwitchUnchanged();
}

/// The fetch or the commit failed. The previous semester and its data are
/// still the ones the app is using.
final class SemesterSwitchFailed extends SemesterSwitchOutcome {
  const SemesterSwitchFailed(this.message);

  final String message;
}

/// The session changed while the switch was fetching (a logout or another
/// account), so its result was discarded instead of written.
final class SemesterSwitchAbandoned extends SemesterSwitchOutcome {
  const SemesterSwitchAbandoned();
}

/// The new data was fetched and committed for [semesterId].
final class SemesterSwitchSucceeded extends SemesterSwitchOutcome {
  const SemesterSwitchSucceeded({required this.semesterId, required this.user});

  final String semesterId;
  final User user;
}

/// Fetches a whole user graph for one semester.
typedef SemesterFetcher =
    Future<Either<Failure, User>> Function(String semSubId);

/// Writes the semester and its freshly fetched graph as the current session.
typedef SemesterCommitter =
    Future<void> Function(Credentials newCredentials, User user);

/// Puts the previous credentials back after a failed commit.
typedef SemesterRollback = Future<void> Function(Credentials previous);

/// Runs [body] with no other session write (login, logout) in between.
typedef SessionExclusive = Future<void> Function(Future<void> Function() body);

/// Switches the whole app to [semester], fetching before writing anything.
///
/// A fetch failure (including a cancelled OTP) returns [SemesterSwitchFailed]
/// without calling [commit], so the stored semester id and the user graph on
/// screen stay on the old semester. Only a successful fetch reaches [commit];
/// if that write fails, [rollback] restores the previous semester id so the
/// two cannot disagree.
Future<SemesterSwitchOutcome> switchSemester({
  required SemesterInfo semester,
  required Credentials credentials,
  required SemesterFetcher fetch,
  required SemesterCommitter commit,
  required SemesterRollback rollback,
  bool Function()? isCurrent,
  SessionExclusive? exclusive,
}) async {
  if (semester.id == credentials.semSubId) {
    return const SemesterSwitchUnchanged();
  }

  final stillCurrent = isCurrent ?? () => true;
  final guard = exclusive ?? (body) => body();

  final Either<Failure, User> fetched;
  try {
    fetched = await fetch(semester.id);
  } catch (e) {
    return SemesterSwitchFailed(e.toString());
  }

  switch (fetched) {
    case Left(value: final failure):
      return SemesterSwitchFailed(failure.message);

    case Right(value: final user):
      // The session check and every write share one exclusive section, so a
      // logout cannot slip in after the check and be undone by the writes.
      SemesterSwitchOutcome outcome = SemesterSwitchSucceeded(
        semesterId: semester.id,
        user: user,
      );
      await guard(() async {
        if (!stillCurrent()) {
          outcome = const SemesterSwitchAbandoned();
          return;
        }
        try {
          await commit(credentials.copyWith(semSubId: semester.id), user);
        } catch (_) {
          await _rollback(rollback, credentials);
          outcome = const SemesterSwitchFailed(
            'Could not save the new semester. Please try again.',
          );
        }
      });
      return outcome;
  }
}

Future<void> _rollback(SemesterRollback rollback, Credentials previous) async {
  try {
    await rollback(previous);
  } catch (_) {
    // Best effort. The fetch already failed, or the commit failed before it
    // could replace the graph, and the caller still has the previous id.
  }
}

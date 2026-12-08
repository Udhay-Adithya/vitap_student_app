import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_generation.g.dart';

/// Identifies the account and semester a piece of work started against.
///
/// Logging out, signing in another account and committing a semester switch
/// all advance it. Work that captured an older value must drop its result
/// rather than write it over the newer session.
@Riverpod(keepAlive: true)
class SessionGeneration extends _$SessionGeneration {
  @override
  int build() => 0;

  /// Marks every result captured before now as stale.
  void advance() => state = state + 1;
}

/// Whether a result that started at [startedAt] may still be written.
bool isCurrentSessionGeneration(int startedAt, int current) =>
    startedAt == current;

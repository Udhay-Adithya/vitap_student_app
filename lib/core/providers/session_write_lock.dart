import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_write_lock.g.dart';

/// Runs writes that replace the signed-in session one at a time.
///
/// Logging in, logging out and committing a semester switch each write
/// credentials, the semester cache and the user graph in several awaited
/// steps. Without this, a logout could land between a switch's credential
/// write and its graph write, and the switch would recreate the account the
/// logout just cleared. A body that throws does not block the next one.
class SessionWriteLock {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() body) {
    final result = _tail.then((_) => body());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

@Riverpod(keepAlive: true)
SessionWriteLock sessionWriteLock(Ref ref) => SessionWriteLock();

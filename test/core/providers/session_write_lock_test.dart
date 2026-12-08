import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/providers/session_write_lock.dart';

void main() {
  group('SessionWriteLock', () {
    /// A logout used to be able to run between a semester switch's credential
    /// write and its graph write. Bodies must run strictly one after another.
    test('runs bodies one at a time, in order', () async {
      final lock = SessionWriteLock();
      final events = <String>[];
      final gate = Completer<void>();

      final first = lock.run(() async {
        events.add('first start');
        await gate.future;
        events.add('first end');
      });
      final second = lock.run(() async => events.add('second'));

      await pumpEventQueue();
      expect(events, ['first start']);

      gate.complete();
      await Future.wait([first, second]);
      expect(events, ['first start', 'first end', 'second']);
    });

    /// A failed write must not leave every later login or logout waiting.
    test('a body that throws does not block the next one', () async {
      final lock = SessionWriteLock();

      await expectLater(
        lock.run<void>(() async => throw StateError('write failed')),
        throwsStateError,
      );
      expect(await lock.run(() async => 'next'), 'next');
    });
  });
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_write_lock.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sessionWriteLock)
final sessionWriteLockProvider = SessionWriteLockProvider._();

final class SessionWriteLockProvider
    extends
        $FunctionalProvider<
          SessionWriteLock,
          SessionWriteLock,
          SessionWriteLock
        >
    with $Provider<SessionWriteLock> {
  SessionWriteLockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionWriteLockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionWriteLockHash();

  @$internal
  @override
  $ProviderElement<SessionWriteLock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionWriteLock create(Ref ref) {
    return sessionWriteLock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionWriteLock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionWriteLock>(value),
    );
  }
}

String _$sessionWriteLockHash() => r'1b58f488c73910764a2d84aada098103585663d0';

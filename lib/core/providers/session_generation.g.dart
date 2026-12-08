// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_generation.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Identifies the account and semester a piece of work started against.
///
/// Logging out, signing in another account and committing a semester switch
/// all advance it. Work that captured an older value must drop its result
/// rather than write it over the newer session.

@ProviderFor(SessionGeneration)
final sessionGenerationProvider = SessionGenerationProvider._();

/// Identifies the account and semester a piece of work started against.
///
/// Logging out, signing in another account and committing a semester switch
/// all advance it. Work that captured an older value must drop its result
/// rather than write it over the newer session.
final class SessionGenerationProvider
    extends $NotifierProvider<SessionGeneration, int> {
  /// Identifies the account and semester a piece of work started against.
  ///
  /// Logging out, signing in another account and committing a semester switch
  /// all advance it. Work that captured an older value must drop its result
  /// rather than write it over the newer session.
  SessionGenerationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionGenerationProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionGenerationHash();

  @$internal
  @override
  SessionGeneration create() => SessionGeneration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$sessionGenerationHash() => r'f19abbf134469070a5580fe70ee03f90c5e9f70e';

/// Identifies the account and semester a piece of work started against.
///
/// Logging out, signing in another account and committing a semester switch
/// all advance it. Work that captured an older value must drop its result
/// rather than write it over the newer session.

abstract class _$SessionGeneration extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

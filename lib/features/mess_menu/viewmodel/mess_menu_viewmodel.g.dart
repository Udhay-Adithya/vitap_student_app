// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mess_menu_viewmodel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds and manages the student's locally stored mess menu.

@ProviderFor(MessMenuViewModel)
final messMenuViewModelProvider = MessMenuViewModelProvider._();

/// Holds and manages the student's locally stored mess menu.
final class MessMenuViewModelProvider
    extends $AsyncNotifierProvider<MessMenuViewModel, MessMenuLoadResult> {
  /// Holds and manages the student's locally stored mess menu.
  MessMenuViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messMenuViewModelProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messMenuViewModelHash();

  @$internal
  @override
  MessMenuViewModel create() => MessMenuViewModel();
}

String _$messMenuViewModelHash() => r'710b79d0e33c2a4a622fd3ef8c70b045129fae60';

/// Holds and manages the student's locally stored mess menu.

abstract class _$MessMenuViewModel extends $AsyncNotifier<MessMenuLoadResult> {
  FutureOr<MessMenuLoadResult> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<MessMenuLoadResult>, MessMenuLoadResult>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MessMenuLoadResult>, MessMenuLoadResult>,
              AsyncValue<MessMenuLoadResult>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

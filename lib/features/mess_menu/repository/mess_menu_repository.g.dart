// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mess_menu_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(messMenuRepository)
final messMenuRepositoryProvider = MessMenuRepositoryProvider._();

final class MessMenuRepositoryProvider
    extends
        $FunctionalProvider<
          MessMenuRepository,
          MessMenuRepository,
          MessMenuRepository
        >
    with $Provider<MessMenuRepository> {
  MessMenuRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messMenuRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messMenuRepositoryHash();

  @$internal
  @override
  $ProviderElement<MessMenuRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MessMenuRepository create(Ref ref) {
    return messMenuRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MessMenuRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MessMenuRepository>(value),
    );
  }
}

String _$messMenuRepositoryHash() =>
    r'c6453b37372c5877f97a7ee74456ae6cac4ee0e2';

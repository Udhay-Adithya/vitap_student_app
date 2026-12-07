// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outing_reports_viewmodel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(GeneralOutingReportsViewModel)
final generalOutingReportsViewModelProvider =
    GeneralOutingReportsViewModelProvider._();

final class GeneralOutingReportsViewModelProvider
    extends
        $NotifierProvider<
          GeneralOutingReportsViewModel,
          AsyncValue<List<GeneralOutingReport>>?
        > {
  GeneralOutingReportsViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'generalOutingReportsViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$generalOutingReportsViewModelHash();

  @$internal
  @override
  GeneralOutingReportsViewModel create() => GeneralOutingReportsViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<GeneralOutingReport>>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<AsyncValue<List<GeneralOutingReport>>?>(value),
    );
  }
}

String _$generalOutingReportsViewModelHash() =>
    r'7d1cb92f52616e067215209459b48e9e1c600aa7';

abstract class _$GeneralOutingReportsViewModel
    extends $Notifier<AsyncValue<List<GeneralOutingReport>>?> {
  AsyncValue<List<GeneralOutingReport>>? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<GeneralOutingReport>>?,
              AsyncValue<List<GeneralOutingReport>>?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<GeneralOutingReport>>?,
                AsyncValue<List<GeneralOutingReport>>?
              >,
              AsyncValue<List<GeneralOutingReport>>?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// Vacation requests, straight from VTOP.
///
/// Not cached on the device: the general outing cache is an ObjectBox box, and
/// a second one is a schema change that this list, fetched only when its
/// history page is opened, has not needed yet.

@ProviderFor(VacationReportsViewModel)
final vacationReportsViewModelProvider = VacationReportsViewModelProvider._();

/// Vacation requests, straight from VTOP.
///
/// Not cached on the device: the general outing cache is an ObjectBox box, and
/// a second one is a schema change that this list, fetched only when its
/// history page is opened, has not needed yet.
final class VacationReportsViewModelProvider
    extends
        $NotifierProvider<
          VacationReportsViewModel,
          AsyncValue<List<GeneralOutingReport>>?
        > {
  /// Vacation requests, straight from VTOP.
  ///
  /// Not cached on the device: the general outing cache is an ObjectBox box, and
  /// a second one is a schema change that this list, fetched only when its
  /// history page is opened, has not needed yet.
  VacationReportsViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'vacationReportsViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$vacationReportsViewModelHash();

  @$internal
  @override
  VacationReportsViewModel create() => VacationReportsViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<GeneralOutingReport>>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<AsyncValue<List<GeneralOutingReport>>?>(value),
    );
  }
}

String _$vacationReportsViewModelHash() =>
    r'631ffd4508ad09d435dbfa7952bb33c7fc12c03f';

/// Vacation requests, straight from VTOP.
///
/// Not cached on the device: the general outing cache is an ObjectBox box, and
/// a second one is a schema change that this list, fetched only when its
/// history page is opened, has not needed yet.

abstract class _$VacationReportsViewModel
    extends $Notifier<AsyncValue<List<GeneralOutingReport>>?> {
  AsyncValue<List<GeneralOutingReport>>? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<GeneralOutingReport>>?,
              AsyncValue<List<GeneralOutingReport>>?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<GeneralOutingReport>>?,
                AsyncValue<List<GeneralOutingReport>>?
              >,
              AsyncValue<List<GeneralOutingReport>>?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

@ProviderFor(WeekendOutingReportsViewModel)
final weekendOutingReportsViewModelProvider =
    WeekendOutingReportsViewModelProvider._();

final class WeekendOutingReportsViewModelProvider
    extends
        $NotifierProvider<
          WeekendOutingReportsViewModel,
          AsyncValue<List<WeekendOutingReport>>?
        > {
  WeekendOutingReportsViewModelProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weekendOutingReportsViewModelProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weekendOutingReportsViewModelHash();

  @$internal
  @override
  WeekendOutingReportsViewModel create() => WeekendOutingReportsViewModel();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<List<WeekendOutingReport>>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<AsyncValue<List<WeekendOutingReport>>?>(value),
    );
  }
}

String _$weekendOutingReportsViewModelHash() =>
    r'ed9acfee0586ff5dc0b175c757168c4a0df8f47a';

abstract class _$WeekendOutingReportsViewModel
    extends $Notifier<AsyncValue<List<WeekendOutingReport>>?> {
  AsyncValue<List<WeekendOutingReport>>? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<List<WeekendOutingReport>>?,
              AsyncValue<List<WeekendOutingReport>>?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<WeekendOutingReport>>?,
                AsyncValue<List<WeekendOutingReport>>?
              >,
              AsyncValue<List<WeekendOutingReport>>?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

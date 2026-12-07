// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outing_submission_viewmodel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Applies for, or withdraws, a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.

@ProviderFor(LeaveSubmission)
final leaveSubmissionProvider = LeaveSubmissionFamily._();

/// Applies for, or withdraws, a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.
final class LeaveSubmissionProvider
    extends $NotifierProvider<LeaveSubmission, AsyncValue<String>?> {
  /// Applies for, or withdraws, a general outing or a vacation.
  ///
  /// One provider per [LeaveKind], so the General and Vacation tabs each only
  /// hear about their own requests.
  LeaveSubmissionProvider._({
    required LeaveSubmissionFamily super.from,
    required LeaveKind super.argument,
  }) : super(
         retry: null,
         name: r'leaveSubmissionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$leaveSubmissionHash();

  @override
  String toString() {
    return r'leaveSubmissionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  LeaveSubmission create() => LeaveSubmission();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<String>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<String>?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LeaveSubmissionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$leaveSubmissionHash() => r'4fa0a4a757dfd5f5cc994ac3db2a66c01d418745';

/// Applies for, or withdraws, a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.

final class LeaveSubmissionFamily extends $Family
    with
        $ClassFamilyOverride<
          LeaveSubmission,
          AsyncValue<String>?,
          AsyncValue<String>?,
          AsyncValue<String>?,
          LeaveKind
        > {
  LeaveSubmissionFamily._()
    : super(
        retry: null,
        name: r'leaveSubmissionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Applies for, or withdraws, a general outing or a vacation.
  ///
  /// One provider per [LeaveKind], so the General and Vacation tabs each only
  /// hear about their own requests.

  LeaveSubmissionProvider call(LeaveKind kind) =>
      LeaveSubmissionProvider._(argument: kind, from: this);

  @override
  String toString() => r'leaveSubmissionProvider';
}

/// Applies for, or withdraws, a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.

abstract class _$LeaveSubmission extends $Notifier<AsyncValue<String>?> {
  late final _$args = ref.$arg as LeaveKind;
  LeaveKind get kind => _$args;

  AsyncValue<String>? build(LeaveKind kind);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String>?, AsyncValue<String>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String>?, AsyncValue<String>?>,
              AsyncValue<String>?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(WeekendOutingSubmission)
final weekendOutingSubmissionProvider = WeekendOutingSubmissionProvider._();

final class WeekendOutingSubmissionProvider
    extends $NotifierProvider<WeekendOutingSubmission, AsyncValue<String>?> {
  WeekendOutingSubmissionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weekendOutingSubmissionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weekendOutingSubmissionHash();

  @$internal
  @override
  WeekendOutingSubmission create() => WeekendOutingSubmission();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<String>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<String>?>(value),
    );
  }
}

String _$weekendOutingSubmissionHash() =>
    r'bda317e7461865a5ef7f9ed5366e6633fe3ac581';

abstract class _$WeekendOutingSubmission
    extends $Notifier<AsyncValue<String>?> {
  AsyncValue<String>? build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String>?, AsyncValue<String>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String>?, AsyncValue<String>?>,
              AsyncValue<String>?,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outing_submission_viewmodel.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Applies for a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.

@ProviderFor(LeaveSubmission)
final leaveSubmissionProvider = LeaveSubmissionFamily._();

/// Applies for a general outing or a vacation.
///
/// One provider per [LeaveKind], so the General and Vacation tabs each only
/// hear about their own requests.
final class LeaveSubmissionProvider
    extends $NotifierProvider<LeaveSubmission, AsyncValue<String>?> {
  /// Applies for a general outing or a vacation.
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

String _$leaveSubmissionHash() => r'e8359f182dd3b7c972d1d37769e9c7febdb180cd';

/// Applies for a general outing or a vacation.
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

  /// Applies for a general outing or a vacation.
  ///
  /// One provider per [LeaveKind], so the General and Vacation tabs each only
  /// hear about their own requests.

  LeaveSubmissionProvider call(LeaveKind kind) =>
      LeaveSubmissionProvider._(argument: kind, from: this);

  @override
  String toString() => r'leaveSubmissionProvider';
}

/// Applies for a general outing or a vacation.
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

/// Withdraws a general outing or vacation request VTOP still lets go of.
///
/// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
/// under the history page and treat any result there as a request just
/// applied, with a success snackbar and a review prompt.

@ProviderFor(LeaveDeletion)
final leaveDeletionProvider = LeaveDeletionFamily._();

/// Withdraws a general outing or vacation request VTOP still lets go of.
///
/// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
/// under the history page and treat any result there as a request just
/// applied, with a success snackbar and a review prompt.
final class LeaveDeletionProvider
    extends $NotifierProvider<LeaveDeletion, AsyncValue<String>?> {
  /// Withdraws a general outing or vacation request VTOP still lets go of.
  ///
  /// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
  /// under the history page and treat any result there as a request just
  /// applied, with a success snackbar and a review prompt.
  LeaveDeletionProvider._({
    required LeaveDeletionFamily super.from,
    required LeaveKind super.argument,
  }) : super(
         retry: null,
         name: r'leaveDeletionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$leaveDeletionHash();

  @override
  String toString() {
    return r'leaveDeletionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  LeaveDeletion create() => LeaveDeletion();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<String>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<String>?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is LeaveDeletionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$leaveDeletionHash() => r'90bb688d75a381296cda08225e2ed20aa60d445d';

/// Withdraws a general outing or vacation request VTOP still lets go of.
///
/// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
/// under the history page and treat any result there as a request just
/// applied, with a success snackbar and a review prompt.

final class LeaveDeletionFamily extends $Family
    with
        $ClassFamilyOverride<
          LeaveDeletion,
          AsyncValue<String>?,
          AsyncValue<String>?,
          AsyncValue<String>?,
          LeaveKind
        > {
  LeaveDeletionFamily._()
    : super(
        retry: null,
        name: r'leaveDeletionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Withdraws a general outing or vacation request VTOP still lets go of.
  ///
  /// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
  /// under the history page and treat any result there as a request just
  /// applied, with a success snackbar and a review prompt.

  LeaveDeletionProvider call(LeaveKind kind) =>
      LeaveDeletionProvider._(argument: kind, from: this);

  @override
  String toString() => r'leaveDeletionProvider';
}

/// Withdraws a general outing or vacation request VTOP still lets go of.
///
/// Kept apart from [LeaveSubmission] on purpose: the request tabs stay mounted
/// under the history page and treat any result there as a request just
/// applied, with a success snackbar and a review prompt.

abstract class _$LeaveDeletion extends $Notifier<AsyncValue<String>?> {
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

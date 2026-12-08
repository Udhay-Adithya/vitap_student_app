import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:objectbox/objectbox.dart';
import 'package:vit_ap_student_app/core/error/failure.dart';
import 'package:vit_ap_student_app/core/models/academic_calendar.dart';
import 'package:vit_ap_student_app/core/providers/session_generation.dart';
import 'package:vit_ap_student_app/features/academic_calendar/repository/academic_calendar_repository.dart';
import 'package:vit_ap_student_app/features/academic_calendar/viewmodel/academic_calendar_viewmodel.dart';

import '../../helpers/provider_harness.dart';

AcademicCalendar _calendarFor(String semesterId) => AcademicCalendar(
  semesterId: semesterId,
  classGroupId: 'ALL',
  months: ToMany<CalendarMonthRef>(items: []),
  days: ToMany<CalendarDay>(items: []),
);

class _FakeCalendarRepository extends Fake
    implements AcademicCalendarRepository {
  final pending = Completer<Either<Failure, AcademicCalendar>>();
  final stored = <String, AcademicCalendar>{};

  @override
  AcademicCalendar? cached({
    required String semSubId,
    String classGroupId = defaultClassGroup,
  }) => stored[semSubId];

  @override
  Future<Either<Failure, AcademicCalendar>> fetchCalendar({
    required String registrationNumber,
    required String password,
    required String semSubId,
    String classGroupId = defaultClassGroup,
  }) => pending.future;
}

void main() {
  /// The bug this locks down: a refresh tapped while a semester switch was
  /// fetching published the old semester's calendar after the switch, over
  /// the new semester's stored one.
  test(
    'a refresh that outlives a semester switch shows the new semester',
    () async {
      final deps = testDependencies(
        credentials: testCredentials(semSubId: 'OLD'),
      );
      final repository = _FakeCalendarRepository()
        ..stored['NEW'] = _calendarFor('NEW');
      final container = ProviderContainer(
        overrides: [
          ...deps.overrides,
          academicCalendarRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(
        academicCalendarViewModelProvider,
        (_, _) {},
      );
      addTearDown(sub.close);

      final refreshing = container
          .read(academicCalendarViewModelProvider.notifier)
          .refreshCalendar();
      await pumpEventQueue();

      deps.secureStorage.saved = testCredentials(semSubId: 'NEW');
      container.read(sessionGenerationProvider.notifier).advance();
      repository.pending.complete(Right(_calendarFor('OLD')));
      await refreshing;

      expect(
        container.read(academicCalendarViewModelProvider).value?.semesterId,
        'NEW',
      );
    },
  );
}

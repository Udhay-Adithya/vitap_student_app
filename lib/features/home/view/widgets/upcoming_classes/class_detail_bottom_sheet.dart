import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vit_ap_student_app/core/constants/attendance_constants.dart';
import 'package:vit_ap_student_app/core/models/attendance.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/utils/attendance_standing.dart';
import 'package:vit_ap_student_app/core/utils/format_to_12_hour.dart';
import 'package:vit_ap_student_app/features/attendance/view/widgets/attendance_bottom_sheet.dart';
import 'package:vit_ap_student_app/features/home/utils/class_attendance_match.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/upcoming_classes/class_occurrence.dart';

/// The full record for a single class.
///
/// The cards in the Today stack deliberately show only what you decide with at a
/// glance — time, course, room. Everything else that used to compete for space on
/// the card (faculty, course code, slot) lives here, one tap away.
void showClassDetailBottomSheet(
  BuildContext context,
  ClassOccurrence occurrence,
) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (BuildContext context) =>
        _ClassDetailSheet(occurrence: occurrence),
  );
}

class _ClassDetailSheet extends ConsumerWidget {
  const _ClassDetailSheet({required this.occurrence});

  final ClassOccurrence occurrence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final ClassPhase phase = occurrence.phaseAt(now);
    final List<Attendance> records =
        ref.watch(currentUserProvider)?.attendance.toList() ??
        const <Attendance>[];

    // Timetable rows do not carry VTOP's class number, so this normally matches
    // on course code plus type, with slot as the fallback for slot-based codes.
    final Attendance? attendance = findAttendanceForClass(
      attendances: records,
      courseCode: occurrence.info.courseCode,
      courseType: occurrence.info.courseType,
      slot: occurrence.info.slot,
    );

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              occurrence.info.courseName ?? 'Class',
              style: tt.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _Chip(label: _phaseLabel(phase, occurrence, now)),
                if ((occurrence.info.courseType ?? '').isNotEmpty)
                  _Chip(label: occurrence.info.courseType!),
                if ((occurrence.info.slot ?? '').isNotEmpty)
                  _Chip(label: 'Slot ${occurrence.info.slot}'),
              ],
            ),
            const SizedBox(height: 20),
            if (attendance != null)
              _AttendanceBlock(attendance: attendance)
            else
              const _NoAttendanceHint(),
            const SizedBox(height: 24),
            _DetailRow(
              icon: Icons.schedule_rounded,
              label: 'Time',
              value: formatTimeRange(
                occurrence.info.startTime,
                occurrence.info.endTime,
              ),
            ),
            _DetailRow(
              icon: Icons.place_outlined,
              label: 'Venue',
              value: occurrence.info.venue,
            ),
            _DetailRow(
              icon: Icons.person_outline_rounded,
              label: 'Faculty',
              value: occurrence.info.faculty,
            ),
            _DetailRow(
              icon: Icons.tag_rounded,
              label: 'Course code',
              value: occurrence.info.courseCode,
            ),
          ],
        ),
      ),
    );
  }

  String _phaseLabel(
    ClassPhase phase,
    ClassOccurrence occurrence,
    DateTime now,
  ) {
    switch (phase) {
      case ClassPhase.ongoing:
        final Duration? left = occurrence.remainingAt(now);
        return left == null
            ? 'Happening now'
            : '${formatShortDuration(left)} left';
      case ClassPhase.completed:
        return 'Completed';
      case ClassPhase.upcoming:
        final Duration? until = occurrence.startsInAt(now);
        return until == null
            ? 'Scheduled'
            : 'Starts in ${formatShortDuration(until)}';
    }
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: cs.onSecondaryContainer,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _AttendanceBlock extends StatelessWidget {
  const _AttendanceBlock({required this.attendance});

  final Attendance attendance;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;
    final double percentage =
        double.tryParse(attendance.attendancePercentage) ?? 0.0;
    final AttendanceStanding standing = attendanceStandingFor(percentage);

    final (
      Color accent,
      Color fill,
      Color onFill,
      String label,
      IconData icon,
    ) = switch (standing) {
      AttendanceStanding.safe => (
        cs.primary,
        cs.primaryContainer,
        cs.onPrimaryContainer,
        'Safe',
        Icons.check_circle_outline_rounded,
      ),
      AttendanceStanding.nearThreshold => (
        cs.tertiary,
        cs.tertiaryContainer,
        cs.onTertiaryContainer,
        'Close to ${attendanceThreshold.round()}%',
        Icons.warning_amber_rounded,
      ),
      AttendanceStanding.belowThreshold => (
        cs.error,
        cs.errorContainer,
        cs.onErrorContainer,
        'Below ${attendanceThreshold.round()}%',
        Icons.error_outline_rounded,
      ),
    };

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showAttendanceBottomSheet(context, attendance),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(icon, size: 18, color: accent),
                  const SizedBox(width: 8),
                  Text(
                    'Attendance',
                    style: tt.labelLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    label,
                    style: tt.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: accent),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    '${percentage.toStringAsFixed(0)}%',
                    style: tt.headlineMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${attendance.attendedClasses} / '
                      '${attendance.totalClasses} classes attended',
                      style: tt.bodyMedium?.copyWith(
                        color: onFill.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (percentage / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: onFill.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when no stored attendance row answers this class.
///
/// Deliberately a quiet note rather than an error: attendance is fetched on an
/// explicit tap on its own page, so a missing row only means it has not been
/// refreshed yet, not that anything failed.
class _NoAttendanceHint extends StatelessWidget {
  const _NoAttendanceHint();

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Attendance appears after you refresh it on the Attendance page.',
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;
    final String text = (value ?? '').trim().isEmpty ? '—' : value!.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: cs.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Text(text, style: tt.bodyLarge?.copyWith(color: cs.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

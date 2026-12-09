import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Seven-day Mon–Sun selector for a mess menu month, styled after the
/// Timetable tab strip while showing each day's calendar date underneath.
class MessWeekStrip extends StatelessWidget {
  const MessWeekStrip({
    super.key,
    required this.firstDate,
    required this.lastDate,
    required this.today,
    required this.selectedDate,
    required this.onSelected,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime today;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelected;

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final DateTime first = _dayOnly(firstDate);
    final DateTime last = _dayOnly(lastDate);
    final DateTime todayDay = _dayOnly(today);
    final DateTime selected = _dayOnly(selectedDate);

    final DateTime monday = selected.subtract(
      Duration(days: selected.weekday - 1),
    );
    final List<DateTime> week = List<DateTime>.generate(
      7,
      (int i) => _dayOnly(monday.add(Duration(days: i))),
    );

    final bool canStepBack = monday.isAfter(first);
    final bool canStepForward = week.last.isBefore(last);

    void stepWeek(int delta) {
      final DateTime target = _dayOnly(selected.add(Duration(days: 7 * delta)));
      if (target.isBefore(first)) {
        onSelected(first);
      } else if (target.isAfter(last)) {
        onSelected(last);
      } else {
        onSelected(target);
      }
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (DragEndDetails details) {
        final double velocity = details.primaryVelocity ?? 0;
        if (velocity < -200 && canStepForward) {
          stepWeek(1);
        } else if (velocity > 200 && canStepBack) {
          stepWeek(-1);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: <Widget>[
            IconButton(
              onPressed: canStepBack ? () => stepWeek(-1) : null,
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: 'Previous week',
              visualDensity: VisualDensity.compact,
            ),
            Expanded(
              child: Row(
                children: <Widget>[
                  for (final DateTime date in week)
                    Expanded(
                      child: _DayPill(
                        date: date,
                        outside: date.isBefore(first) || date.isAfter(last),
                        isSelected: date == selected,
                        isToday: date == todayDay,
                        colorScheme: cs,
                        textTheme: tt,
                        onTap: () => onSelected(date),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              onPressed: canStepForward ? () => stepWeek(1) : null,
              icon: const Icon(Icons.chevron_right_rounded),
              tooltip: 'Next week',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.date,
    required this.outside,
    required this.isSelected,
    required this.isToday,
    required this.colorScheme,
    required this.textTheme,
    required this.onTap,
  });

  final DateTime date;
  final bool outside;
  final bool isSelected;
  final bool isToday;
  final ColorScheme colorScheme;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fill = isSelected
        ? colorScheme.secondaryContainer
        : colorScheme.secondaryContainer.withValues(alpha: 0.25);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Opacity(
        opacity: outside ? 0.28 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: outside ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 56,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(12),
                border: !isSelected && isToday
                    ? Border.all(color: colorScheme.primary, width: 1.5)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    DateFormat('EEE').format(date).toUpperCase(),
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? colorScheme.onSecondaryContainer.withValues(
                              alpha: 0.8,
                            )
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${date.day}',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? colorScheme.onSecondaryContainer
                          : isToday
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

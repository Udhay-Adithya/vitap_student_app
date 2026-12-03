import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_rules.dart';

/// Displays one meal slot (Breakfast, Lunch, Snacks, or Dinner) for a day.
///
/// Mirrors [ExamCard]'s hierarchy: a live meal (`NOW`) gets a crisp primary
/// border and soft primary-tinted surface gradient, the upcoming meal (`NEXT`)
/// gets a subtle outline, and past meals dim quietly.
class MessMealCard extends StatelessWidget {
  const MessMealCard({
    super.key,
    required this.meal,
    required this.items,
    required this.window,
    required this.status,
    required this.now,
  });

  final Meal meal;
  final List<MessItem> items;
  final MealWindow window;
  final MealStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final bool isNow = status == MealStatus.now;
    final bool isNext = status == MealStatus.next;
    final bool isPast = status == MealStatus.past;

    final Color titleColor = cs.onSurface;
    final Color subtitleColor = cs.onSurfaceVariant;
    final Color iconContainerColor = isNow
        ? cs.primary.withValues(alpha: 0.12)
        : cs.surfaceContainerHighest;
    final Color iconColor = isNow ? cs.primary : cs.onSurfaceVariant;

    final int minute = now.hour * 60 + now.minute;
    final double progress = window.end > window.start
        ? ((minute - window.start) / (window.end - window.start)).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final int remainingMinutes = (window.end - minute).clamp(0, 1440);

    final Widget card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isNow ? null : cs.surfaceContainerHigh,
        gradient: isNow
            ? LinearGradient(
                colors: <Color>[
                  Color.alphaBlend(
                    cs.primaryContainer.withValues(alpha: 0.14),
                    cs.surfaceContainerHigh,
                  ),
                  Color.alphaBlend(
                    cs.primaryContainer.withValues(alpha: 0.04),
                    cs.surfaceContainerLow,
                  ),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.circular(isNow || isNext ? 24 : 20),
        border: isNow
            ? Border.all(color: cs.primary, width: 2)
            : isNext
            ? Border.all(color: cs.primary.withValues(alpha: 0.45), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconContainerColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(_iconFor(meal), size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      meal.label,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
                    Text(
                      formatMealWindow(window),
                      style: tt.labelMedium?.copyWith(color: subtitleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isNow || isNext)
                _MealStatusPill(label: isNow ? 'NOW' : 'NEXT', isNow: isNow),
            ],
          ),
          if (isNow && window.end > window.start) ...<Widget>[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: cs.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ends in ${_formatRemaining(remainingMinutes)}',
              style: tt.labelSmall?.copyWith(
                color: subtitleColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (items.isEmpty)
            Text(
              'Nothing listed',
              style: tt.bodyMedium?.copyWith(color: subtitleColor),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final MessItem item in items) _DishPill(item: item),
              ],
            ),
        ],
      ),
    );

    return isPast ? Opacity(opacity: 0.62, child: card) : card;
  }

  IconData _iconFor(Meal meal) => switch (meal) {
    Meal.breakfast => Iconsax.sun_1_copy,
    Meal.lunch => Iconsax.reserve_copy,
    Meal.snacks => Iconsax.coffee_copy,
    Meal.dinner => Iconsax.moon_copy,
  };

  String _formatRemaining(int minutes) {
    if (minutes <= 0) return 'now';
    if (minutes < 60) return '${minutes}m';
    final int hours = minutes ~/ 60;
    final int mins = minutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
  }
}

class _MealStatusPill extends StatelessWidget {
  const _MealStatusPill({required this.label, required this.isNow});

  final String label;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final Color accent = isNow ? cs.primary : cs.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isNow
            ? cs.primary.withValues(alpha: 0.16)
            : cs.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (isNow) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _DishPill extends StatelessWidget {
  const _DishPill({required this.item});

  final MessItem item;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final TextTheme tt = Theme.of(context).textTheme;

    final Color bg = item.nonVeg
        ? cs.errorContainer
        : cs.surfaceContainerHighest;
    final Color fg = item.nonVeg ? cs.onErrorContainer : cs.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (item.nonVeg) ...<Widget>[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: cs.error,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              item.name,
              style: tt.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

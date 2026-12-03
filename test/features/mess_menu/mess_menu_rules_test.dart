import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_rules.dart';

MessMenu _menuForDays(List<int> days, {int? month = 11, int? year = 2026}) {
  return MessMenu(
    month: month,
    year: year,
    sheets: <MessSheet>[
      MessSheet(
        name: 'Veg & Non-Veg',
        month: month,
        days: <MessDay>[
          for (final d in days)
            MessDay(
              day: d,
              block: days,
              meals: const <Meal, List<String>>{
                Meal.breakfast: <String>['Idli'],
              },
            ),
        ],
        instructions: const <String>[],
      ),
    ],
  );
}

void main() {
  group('meal windows and live status', () {
    test('round-trips meal windows and falls back per meal', () {
      expect(
        encodeMealWindows(defaultMealWindows),
        '435-540,750-840,990-1095,1155-1260',
      );
      final custom = <Meal, MealWindow>{
        ...defaultMealWindows,
        Meal.lunch: const MealWindow(start: 700, end: 800),
      };
      expect(decodeMealWindows(encodeMealWindows(custom)), custom);
      expect(decodeMealWindows(null), defaultMealWindows);
      expect(decodeMealWindows('junk'), defaultMealWindows);
      expect(
        decodeMealWindows('1-2,oops')[Meal.breakfast],
        const MealWindow(start: 1, end: 2),
      );
      expect(
        decodeMealWindows('1-2,oops')[Meal.lunch],
        defaultMealWindows[Meal.lunch],
      );
    });

    test('formats meal windows cleanly', () {
      expect(
        formatMealWindow(defaultMealWindows[Meal.breakfast]!),
        '7:15–9:00 AM',
      );
      expect(
        formatMealWindow(const MealWindow(start: 690, end: 780)),
        '11:30 AM–1:00 PM',
      );
    });

    test('resolves currentOrNextMeal and mealStatusFor', () {
      expect(currentOrNextMeal(6 * 60), Meal.breakfast);
      expect(currentOrNextMeal(8 * 60), Meal.breakfast);
      expect(currentOrNextMeal(9 * 60), Meal.lunch);
      expect(currentOrNextMeal(21 * 60), isNull);

      final todayAt8Am = DateTime(2026, 11, 10, 8, 0);
      expect(
        mealStatusFor(
          meal: Meal.breakfast,
          date: DateTime(2026, 11, 10),
          now: todayAt8Am,
        ),
        MealStatus.now,
      );
      expect(
        mealStatusFor(
          meal: Meal.lunch,
          date: DateTime(2026, 11, 10),
          now: todayAt8Am,
        ),
        MealStatus.normal,
      );

      final todayAt10Am = DateTime(2026, 11, 10, 10, 0);
      expect(
        mealStatusFor(
          meal: Meal.breakfast,
          date: DateTime(2026, 11, 10),
          now: todayAt10Am,
        ),
        MealStatus.past,
      );
      expect(
        mealStatusFor(
          meal: Meal.lunch,
          date: DateTime(2026, 11, 10),
          now: todayAt10Am,
        ),
        MealStatus.next,
      );

      expect(
        mealStatusFor(
          meal: Meal.breakfast,
          date: DateTime(2026, 11, 9),
          now: todayAt10Am,
        ),
        MealStatus.past,
      );
      expect(
        mealStatusFor(
          meal: Meal.breakfast,
          date: DateTime(2026, 11, 11),
          now: todayAt10Am,
        ),
        MealStatus.normal,
      );
    });
  });

  group('menu phase and expiration', () {
    test('evaluates notStarted, ready, endsSoon, and ended phases', () {
      final menu = _menuForDays(List<int>.generate(30, (i) => i + 1));
      final sheet = menu.sheets.single;

      expect(
        evaluateMessStatus(
          menu: menu,
          sheet: sheet,
          now: DateTime(2026, 10, 30),
        ).phase,
        MessPhase.notStarted,
      );
      expect(
        evaluateMessStatus(
          menu: menu,
          sheet: sheet,
          now: DateTime(2026, 11, 10),
        ).phase,
        MessPhase.ready,
      );

      final endsSoon = evaluateMessStatus(
        menu: menu,
        sheet: sheet,
        now: DateTime(2026, 11, 28),
      );
      expect(endsSoon.phase, MessPhase.endsSoon);
      expect(endsSoon.daysLeft, 2);

      expect(
        evaluateMessStatus(
          menu: menu,
          sheet: sheet,
          now: DateTime(2026, 12, 1),
        ).phase,
        MessPhase.ended,
      );
    });

    test('expires only after the menu month finishes', () {
      final menu = _menuForDays(List<int>.generate(30, (i) => i + 1));
      expect(isMenuExpired(menu, DateTime(2026, 11, 30, 23, 59)), isFalse);
      expect(isMenuExpired(menu, DateTime(2026, 12, 1, 0, 1)), isTrue);

      final undated = _menuForDays(<int>[1, 2], month: null, year: null);
      expect(isMenuExpired(undated, DateTime(2026, 12, 1)), isFalse);
    });
  });
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/repository/mess_menu_repository.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/pages/mess_menu_page.dart';
import 'package:vit_ap_student_app/features/mess_menu/view/widgets/mess_switch_icon.dart';

class _StubMessMenuRepository implements MessMenuRepository {
  _StubMessMenuRepository(this._result, {this.importResult});

  MessMenuLoadResult _result;
  final MessMenuLoadResult? importResult;
  String? selectedSheet;
  bool cleared = false;

  @override
  Future<MessMenuLoadResult> loadSaved() async => _result;

  @override
  Future<MessMenuLoadResult> importXlsxBytes({
    required Uint8List bytes,
    required String fileName,
    bool allowExpired = false,
  }) async {
    _result = importResult ?? _result;
    return _result;
  }

  @override
  Future<void> saveSelectedSheet(String sheetName) async {
    selectedSheet = sheetName;
  }

  @override
  Future<void> clearMenu() async {
    cleared = true;
    _result = const MessMenuLoadResult.empty();
  }
}

MessMenu _sampleMenu() => const MessMenu(
  month: 12,
  year: 2026,
  sheets: <MessSheet>[
    MessSheet(
      name: 'Veg & Non-Veg',
      month: 12,
      days: <MessDay>[
        MessDay(
          day: 3,
          block: <int>[3, 17],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Idli', 'Egg Bhurji (Non-Veg)'],
            Meal.lunch: <String>['White Rice', 'Dal Fry'],
            Meal.snacks: <String>['Samosa (2)'],
            Meal.dinner: <String>['Pulka'],
          },
        ),
        MessDay(
          day: 4,
          block: <int>[4, 18],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Pongal'],
            Meal.lunch: <String>['Jeera Rice'],
            Meal.snacks: <String>['Vada'],
            Meal.dinner: <String>['Chapathi'],
          },
        ),
        MessDay(
          day: 11,
          block: <int>[4, 11],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Poori'],
          },
        ),
      ],
      instructions: <String>['Carry your ID card'],
    ),
    MessSheet(
      name: 'Special',
      month: 12,
      days: <MessDay>[
        MessDay(
          day: 3,
          block: <int>[3, 17],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Masala Dosa'],
            Meal.lunch: <String>['Paneer Biryani'],
            Meal.snacks: <String>['Pav Bhaji'],
            Meal.dinner: <String>['Butter Naan'],
          },
        ),
        MessDay(
          day: 4,
          block: <int>[4, 18],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Special Pongal'],
          },
        ),
        MessDay(
          day: 11,
          block: <int>[4, 11],
          meals: <Meal, List<String>>{
            Meal.breakfast: <String>['Special Poori'],
          },
        ),
      ],
      instructions: <String>[],
    ),
  ],
);

Widget _wrapPage({
  required _StubMessMenuRepository repository,
  required DateTime now,
  Future<PickedMessMenuFile?> Function()? onPickFile,
}) {
  return ProviderScope(
    overrides: [
      analyticsServiceProvider.overrideWithValue(const NoopAnalyticsService()),
      messMenuRepositoryProvider.overrideWithValue(repository),
      messMenuNowProvider.overrideWithValue(now),
    ],
    child: MaterialApp(home: MessMenuPage(onPickFile: onPickFile)),
  );
}

void main() {
  testWidgets('shows expired prompt and imports a picked xlsx file', (
    WidgetTester tester,
  ) async {
    final loadedResult = MessMenuLoadResult.loaded(
      menu: _sampleMenu(),
      fileName: 'Dec Menu.xlsx',
      selectedSheetIndex: 0,
    );
    final repo = _StubMessMenuRepository(
      const MessMenuLoadResult.expired(month: 11, year: 2026),
      importResult: loadedResult,
    );

    await tester.pumpWidget(
      _wrapPage(
        repository: repo,
        now: DateTime(2026, 12, 3, 13, 0),
        onPickFile: () async =>
            (bytes: Uint8List.fromList(<int>[1, 2, 3]), name: 'Dec Menu.xlsx'),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('November menu has ended'), findsOneWidget);
    expect(find.text('Upload .xlsx Menu'), findsOneWidget);

    await tester.tap(find.text('Upload .xlsx Menu'));
    await tester.pump();
    await tester.pump();

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('NOW'), findsOneWidget);
    expect(find.text('White Rice'), findsOneWidget);
  });

  testWidgets(
    'switches sheets, steps weeks, expands instructions, and removes menu',
    (WidgetTester tester) async {
      final repo = _StubMessMenuRepository(
        MessMenuLoadResult.loaded(
          menu: _sampleMenu(),
          fileName: 'Dec Menu.xlsx',
          selectedSheetIndex: 0,
        ),
      );

      await tester.pumpWidget(
        _wrapPage(repository: repo, now: DateTime(2026, 12, 3, 8, 0)),
      );
      await tester.pump();
      await tester.pump();

      // Today (Dec 3) Breakfast is live at 8:00 AM, defaulting to Veg & Non-Veg.
      expect(find.byTooltip('Replace menu'), findsNothing);
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('Veg & Non-Veg'), findsOneWidget);
      expect(find.text('Special'), findsNothing);
      expect(find.text('Type'), findsOneWidget);
      expect(find.byType(MessSwitchIcon), findsOneWidget);
      expect(find.text('NOW'), findsOneWidget);
      expect(find.text('Idli'), findsOneWidget);
      expect(find.text('Egg Bhurji'), findsOneWidget);

      // Tap Type switch button in top bar to switch to Special.
      await tester.tap(find.text('Type'));
      await tester.pump();
      expect(repo.selectedSheet, 'Special');
      expect(find.text('Special'), findsOneWidget);
      expect(find.text('Veg & Non-Veg'), findsNothing);
      expect(find.text('Masala Dosa'), findsOneWidget);

      // Tap Type again to switch back to Veg & Non-Veg, then step weeks.
      await tester.tap(find.text('Type'));
      await tester.pump();
      expect(repo.selectedSheet, 'Veg & Non-Veg');
      expect(find.text('Veg & Non-Veg'), findsOneWidget);
      await tester.tap(find.byTooltip('Next week'));
      await tester.pump();
      await tester.tap(find.text('11'));
      await tester.pump();
      expect(find.text('Poori'), findsOneWidget);

      // Expand instructions at bottom.
      await tester.scrollUntilVisible(
        find.text('Mess Instructions (1)'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Mess Instructions (1)'));
      await tester.pump();
      expect(find.text('1. Carry your ID card'), findsOneWidget);

      // Remove menu via StyledSheet confirmation.
      await tester.tap(find.byTooltip('Remove menu'));
      await tester.pumpAndSettle();
      expect(find.text('Remove mess menu?'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pump();
      await tester.pump();
      expect(repo.cleared, isTrue);
      expect(find.text('No mess menu saved yet'), findsOneWidget);
    },
  );
}

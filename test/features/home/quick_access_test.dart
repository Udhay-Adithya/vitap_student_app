import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/quick_access/quick_access.dart';
import 'package:vit_ap_student_app/features/home/view/widgets/quick_access/quick_access_icon.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('places Mess Menu first and moves Biometric to the 13th slot', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          analyticsServiceProvider.overrideWithValue(
            const NoopAnalyticsService(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              child: SingleChildScrollView(child: QuickAccess()),
            ),
          ),
        ),
      ),
    );

    // Collapsed grid (4 columns x 2 rows = 7 destinations + More).
    expect(find.text('Mess Menu'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.text('Biometric'), findsNothing);

    // Expand to reveal all 13 destinations + Less.
    await tester.tap(find.byIcon(Iconsax.arrow_down_1_copy));
    await tester.pumpAndSettle();

    final List<QuickAccessIcon> tiles = tester
        .widgetList<QuickAccessIcon>(find.byType(QuickAccessIcon))
        .toList();
    final List<String> labels = tiles
        .map((QuickAccessIcon t) => t.text)
        .toList();

    expect(labels, <String>[
      'Mess Menu',
      'VTOP',
      'Exams',
      'Calendar',
      'Outing',
      'Assignments',
      'Course Page',
      'Payments',
      'Faculties',
      'Marks',
      'Grades',
      'Mentor',
      'Biometric',
      'Less',
    ]);
  });
}

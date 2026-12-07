import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/home/model/leave_kind.dart';
import 'package:vit_ap_student_app/features/home/repository/outing_remote_repository.dart';
import 'package:vit_ap_student_app/features/home/utils/outing_rules.dart';
import 'package:vit_ap_student_app/features/home/view/pages/outing/leave_request_tab.dart';

import '../../../helpers/object_box_test_store.dart';
import '../../../helpers/provider_harness.dart';

class _UnusedRepository extends Fake implements OutingRemoteRepository {}

void main() {
  group('leave request form', () {
    Future<void> pump(WidgetTester tester, LeaveKind kind) async {
      final deps = testDependencies(credentials: testCredentials());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...deps.overrides,
            outingRemoteRepositoryProvider.overrideWithValue(
              _UnusedRepository(),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(body: LeaveRequestTab(kind: kind)),
          ),
        ),
      );
    }

    // A tap elsewhere on the form left the keyboard up and the cursor
    // blinking in the field.
    testWidgets('lets go of a field when tapped outside it', (tester) async {
      await pump(tester, LeaveKind.general);

      await tester.tap(find.widgetWithText(TextFormField, 'Place of visit'));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      expect(tester.testTextInput.isVisible, isTrue);

      await tester.tap(find.text('Leaving'));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('lists the rules for its kind under the form', (tester) async {
      await pump(tester, LeaveKind.vacation);

      for (final String rule in leaveRules(LeaveKind.vacation)) {
        expect(find.text(rule), findsOneWidget);
      }
      expect(find.textContaining('Longer trips'), findsNothing);
    });
  }, skip: objectBoxAvailable ? false : objectBoxMissingReason);
}

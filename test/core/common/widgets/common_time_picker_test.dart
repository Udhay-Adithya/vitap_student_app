import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/common/widgets/common_time_picker.dart';

void main() {
  Future<List<String>> pump(WidgetTester tester, {String? selected}) async {
    final List<String> picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            child: CommonTimePicker(
              label: 'Time',
              sheetTitle: 'Returning at',
              selectedTime: selected,
              earliest: const TimeOfDay(hour: 6, minute: 0),
              latest: const TimeOfDay(hour: 20, minute: 0),
              onTimeSelected: picked.add,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(CommonTimePicker));
    await tester.pumpAndSettle();
    return picked;
  }

  // VTOP's return hours stop at 20 and 20 offers only :00. The stock dial
  // let 22:20 be picked and only complained afterwards.
  testWidgets('offers only the window VTOP allows', (tester) async {
    await pump(tester);

    final CupertinoDatePicker wheel = tester.widget(
      find.byType(CupertinoDatePicker),
    );
    expect(wheel.minimumDate?.hour, 6);
    expect(wheel.minimumDate?.minute, 0);
    expect(wheel.maximumDate?.hour, 20);
    expect(wheel.maximumDate?.minute, 0);
    expect(find.text('Between 6:00 AM and 8:00 PM'), findsOneWidget);
    expect(find.text('Returning at'), findsOneWidget);
  });

  testWidgets('pulls an earlier pick back inside the window', (tester) async {
    final List<String> picked = await pump(tester, selected: '22:20');

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(picked, <String>['20:00']);
  });

  testWidgets('keeps a pick that is already inside', (tester) async {
    final List<String> picked = await pump(tester, selected: '09:15');

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(picked, <String>['09:15']);
  });
}

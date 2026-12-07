import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/common/widget/otp_text_field.dart';
import 'package:vit_ap_student_app/core/utils/otp_input.dart';

void main() {
  group('otpInputError', () {
    // Locks down the lockout of December 2026: VTOP switched to mixed codes
    // like these while both OTP sheets still demanded exactly six digits, so
    // nobody could type the code VTOP had just mailed them.
    for (final String code in [
      'DCNp7H=t',
      'K4#h@Erhk',
      '%HC-3tyYL',
      '123456',
    ]) {
      test('accepts $code', () => expect(otpInputError(code), isNull));
    }

    test('accepts any length, short or long', () {
      expect(otpInputError('a'), isNull);
      expect(otpInputError('A1b2C3d4E5f6G7h8'), isNull);
    });

    test('rejects an empty or blank code', () {
      expect(otpInputError(''), isNotNull);
      expect(otpInputError('   \n'), isNotNull);
    });
  });

  group('normalizeOtp', () {
    test('strips whitespace copied along with the code', () {
      expect(normalizeOtp(' %HC-3tyYL \n'), '%HC-3tyYL');
    });

    test('keeps case and symbols exactly', () {
      expect(normalizeOtp('K4#h@Erhk'), 'K4#h@Erhk');
    });
  });

  group('OtpTextField', () {
    Future<TextEditingController> pump(WidgetTester tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: OtpTextField(controller: controller)),
        ),
      );
      return controller;
    }

    testWidgets('takes a long mixed code without truncating it', (
      WidgetTester tester,
    ) async {
      final controller = await pump(tester);
      await tester.enterText(find.byType(TextField), 'A1b2C3d4E5f6G7h8');
      expect(controller.text, 'A1b2C3d4E5f6G7h8');
    });

    testWidgets('keeps symbols and case as typed', (WidgetTester tester) async {
      final controller = await pump(tester);
      await tester.enterText(find.byType(TextField), '%HC-3tyYL');
      expect(controller.text, '%HC-3tyYL');
    });

    testWidgets('drops a pasted line break', (WidgetTester tester) async {
      final controller = await pump(tester);
      await tester.enterText(find.byType(TextField), 'DCNp7H=t\n');
      expect(controller.text, 'DCNp7H=t');
    });

    testWidgets('centres the code and keeps the hint at body size', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final TextField field = tester.widget(find.byType(TextField));
      final BuildContext context = tester.element(find.byType(TextField));
      expect(field.textAlign, TextAlign.center);
      expect(
        field.decoration?.hintStyle?.fontSize,
        Theme.of(context).textTheme.bodyMedium?.fontSize,
      );
    });

    testWidgets('turns off every keyboard rewrite', (
      WidgetTester tester,
    ) async {
      await pump(tester);
      final TextField field = tester.widget(find.byType(TextField));
      expect(field.maxLength, isNull);
      expect(field.autocorrect, isFalse);
      expect(field.enableSuggestions, isFalse);
      expect(field.textCapitalization, TextCapitalization.none);
      expect(field.smartDashesType, SmartDashesType.disabled);
      expect(field.keyboardType, isNot(TextInputType.number));
    });
  });
}

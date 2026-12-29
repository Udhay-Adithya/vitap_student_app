import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/utils/otp_clipboard.dart';

void main() {
  group('otpToAutoSubmit', () {
    String? decide({
      String fieldText = '',
      String? clipboardText,
      String? lastAutoSubmitted,
    }) => otpToAutoSubmit(
      fieldText: fieldText,
      clipboardText: clipboardText,
      lastAutoSubmitted: lastAutoSubmitted,
    );

    test('takes whatever was copied into an empty field, trimmed', () {
      expect(decide(clipboardText: ' %HC-3tyYL\n'), '%HC-3tyYL');
    });

    test('does not judge the shape of what was copied', () {
      // Locks down trusting the clipboard: VTOP's format has changed without
      // notice before, and a shape check would quietly stop auto-filling.
      expect(decide(clipboardText: 'a'), 'a');
      expect(decide(clipboardText: 'A1b2C3d4E5f6G7h8'), 'A1b2C3d4E5f6G7h8');
    });

    test('leaves a field the student has typed in alone', () {
      expect(decide(fieldText: 'K4#h', clipboardText: 'DCNp7H=t'), isNull);
    });

    test('treats a field holding only whitespace as empty', () {
      expect(decide(fieldText: '  ', clipboardText: 'DCNp7H=t'), 'DCNp7H=t');
    });

    test('does nothing with an empty or blank clipboard', () {
      expect(decide(), isNull);
      expect(decide(clipboardText: ''), isNull);
      expect(decide(clipboardText: ' \n'), isNull);
    });

    test('does not submit the same code twice', () {
      // Locks down a rejected code being resubmitted on every return.
      expect(
        decide(clipboardText: 'DCNp7H=t\n', lastAutoSubmitted: 'DCNp7H=t'),
        isNull,
      );
    });

    test('submits a newly copied code after an earlier one', () {
      expect(
        decide(clipboardText: 'K4#h@Erhk', lastAutoSubmitted: 'DCNp7H=t'),
        'K4#h@Erhk',
      );
    });
  });
}

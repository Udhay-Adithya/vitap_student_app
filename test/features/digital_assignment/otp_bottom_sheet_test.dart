import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/digital_assignment/model/digital_assignment_model.dart';
import 'package:vit_ap_student_app/features/digital_assignment/view/widgets/otp_bottom_sheet.dart';
import 'package:vit_ap_student_app/features/digital_assignment/viewmodel/upload_assignment_viewmodel.dart';

import '../../helpers/fake_clipboard.dart';
import '../../helpers/small_phone.dart';

class _FakeUploadAssignmentViewModel extends UploadAssignmentViewModel {
  _FakeUploadAssignmentViewModel(this.submitted);

  final List<String> submitted;

  @override
  AsyncValue<String>? build() => null;

  @override
  Future<void> submitOtp({required String otpEmail}) async {
    submitted.add(otpEmail);
    state = const AsyncValue.error(
      'Incorrect OTP. Please try again.',
      StackTrace.empty,
    );
  }
}

void main() {
  late FakeClipboard clipboard;
  late List<String> submitted;

  setUp(() {
    clipboard = FakeClipboard();
    submitted = [];
  });

  Future<void> pumpSheet(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          uploadAssignmentViewModelProvider.overrideWith(
            () => _FakeUploadAssignmentViewModel(submitted),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            // As in the real modal sheet.
            resizeToAvoidBottomInset: false,
            body: OtpBottomSheet(
              assignment: DigitalAssignment(
                serialNumber: '1',
                classId: 'AP2026272000001',
                courseCode: 'CSE1001',
                courseTitle: 'Problem Solving',
                courseType: 'ETH',
                faculty: 'Faculty',
                details: const [],
              ),
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('submits a code copied while away', (tester) async {
    await pumpSheet(tester);
    clipboard.text = ' K4#h@Erhk ';

    await returnToApp(tester);

    expect(submitted, ['K4#h@Erhk']);
    expect(fieldText(tester), 'K4#h@Erhk');
  });

  testWidgets('leaves a partly typed code alone', (tester) async {
    await pumpSheet(tester);
    await tester.enterText(find.byType(TextField), 'K4#');
    clipboard.text = 'DCNp7H=t';

    await returnToApp(tester);

    expect(submitted, isEmpty);
    expect(fieldText(tester), 'K4#');
  });

  testWidgets('does not resubmit a rejected code on the next return', (
    tester,
  ) async {
    // Locks down a wrong code being sent again on every return.
    await pumpSheet(tester);
    clipboard.text = 'K4#h@Erhk';

    await returnToApp(tester);
    expect(find.text('Incorrect OTP. Please try again.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await returnToApp(tester);

    expect(submitted, ['K4#h@Erhk']);
  });

  testWidgets('shows an Open Gmail button', (tester) async {
    await pumpSheet(tester);
    expect(find.text('Open Gmail'), findsOneWidget);
  });

  testWidgets('opens without the keyboard', (tester) async {
    // Locks down the keyboard opening before the student has the code.
    await pumpSheet(tester);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('scrolls when the keyboard leaves too little room', (
    tester,
  ) async {
    // Locks down the buttons being cut off below the keyboard.
    useSmallPhoneWithKeyboard(tester);
    await pumpSheet(tester);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Submit').hitTestable(), findsOneWidget);
  });
}

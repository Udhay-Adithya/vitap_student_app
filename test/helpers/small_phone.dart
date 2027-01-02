import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 360x640 screen with a 300px keyboard open.
void useSmallPhoneWithKeyboard(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 640);
  tester.view.viewInsets = const FakeViewPadding(bottom: 300);
  addTearDown(tester.view.reset);
}

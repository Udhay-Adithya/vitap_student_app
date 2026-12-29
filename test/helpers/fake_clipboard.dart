import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the system clipboard, which a test has no access to.
class FakeClipboard {
  FakeClipboard() {
    _messenger.setMockMethodCallHandler(SystemChannels.platform, _handle);
    addTearDown(
      () => _messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  String? text;
  int reads = 0;

  TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<Object?> _handle(MethodCall call) async {
    switch (call.method) {
      case 'Clipboard.hasStrings':
        return {'value': text?.isNotEmpty ?? false};
      case 'Clipboard.getData':
        reads++;
        return text == null ? null : {'text': text};
    }
    return null;
  }
}

/// Leaves the app and comes back, the way a student does to copy the code.
Future<void> returnToApp(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
  await tester.pump();
}

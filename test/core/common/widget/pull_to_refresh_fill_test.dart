import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/common/widget/pull_to_refresh_fill.dart';

void main() {
  // An empty history page wrapped its message in a bare Center, which gave
  // the RefreshIndicator nothing to scroll, so pulling did nothing.
  testWidgets('a pull on a centred empty state still refreshes', (
    tester,
  ) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async => refreshes++,
            child: const PullToRefreshFill(child: Text('Nothing here')),
          ),
        ),
      ),
    );

    final Offset message = tester.getCenter(find.text('Nothing here'));
    final Size screen = tester.getSize(find.byType(Scaffold));
    expect(message.dy, closeTo(screen.height / 2, 1));

    await tester.fling(find.text('Nothing here'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  });
}

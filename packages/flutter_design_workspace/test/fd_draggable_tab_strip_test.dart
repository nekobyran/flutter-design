import 'package:flutter/material.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('async close policy can veto and then approve tab removal', (
    tester,
  ) async {
    final session = FdBasicTabSession(id: 'a');
    addTearDown(session.dispose);
    final tab = FdWorkspaceTab(
      id: 'a',
      title: 'A',
      session: session,
      builder: (_, __) => const SizedBox.shrink(),
    );
    final controller = FdTabController(tabs: <FdWorkspaceTab>[tab]);
    addTearDown(controller.dispose);

    var allowClose = false;
    var closedCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FdDraggableTabStrip(
            controller: controller,
            onCloseRequested: (_) async => allowClose,
            onClosed: (_) => closedCount += 1,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(controller.tabs, <FdWorkspaceTab>[tab]);
    expect(closedCount, 0);

    allowClose = true;
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(controller.tabs, isEmpty);
    expect(closedCount, 1);
  });
}

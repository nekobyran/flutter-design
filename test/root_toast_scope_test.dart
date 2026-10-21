import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/shared/widgets/app_toast.dart';
import 'package:flutter_design/src/shared/windows_app_shell.dart';

import 'support/showcase/glass_prewarm.dart';

void main() {
  setUpAll(prewarmShowcaseGlassForWidgetTests);

  testWidgets('root wires one toast scope above the shell navigator', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();

    final shell = find.byType(AppWindowsShell);
    final host = find.byType(AppToastHost);
    final navigator = find.byType(Navigator);
    expect(shell, findsOneWidget);
    expect(host, findsOneWidget);
    expect(navigator, findsWidgets);

    // The scope sits above the shell, so every route pushed on the Navigator
    // reads the same feedback controller.
    expect(
      find.ancestor(of: shell, matching: find.byType(AppToastScope)),
      findsOneWidget,
    );
    // The host stays inside the shell child, below the caption chrome, so a
    // top-right toast clears the custom caption instead of covering it.
    expect(
      find.ancestor(of: host, matching: find.byType(AppWindowsShell)),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: navigator.first, matching: find.byType(AppToastHost)),
      findsOneWidget,
    );

    final controller = AppToastScope.of(tester.element(navigator.first));
    controller.show(message: '根作用域反馈', placement: AppToastPlacement.topRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('根作用域反馈'), findsOneWidget);
    final captionInset = MediaQuery.paddingOf(tester.element(host)).top;
    expect(
      tester.getTopLeft(find.text('根作用域反馈')).dy,
      greaterThanOrEqualTo(captionInset),
    );
    expect(tester.takeException(), isNull);
  });
}

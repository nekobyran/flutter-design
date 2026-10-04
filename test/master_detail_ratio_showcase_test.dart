import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final kind in [
    ControlDemoKind.adaptiveMasterDetail,
    ControlDemoKind.sidebarMasterDetail,
  ]) {
    testWidgets('$kind has a working ratio handle that shrinks after release', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final oldStrategy = FocusManager.instance.highlightStrategy;
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = oldStrategy);
      await tester.pumpWidget(
        MaterialApp(
          home: ControlTestPage(
            definition: controlCatalog.singleWhere((item) => item.kind == kind),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final pane = find.byKey(
        ValueKey(
          kind == ControlDemoKind.adaptiveMasterDetail
              ? 'standard-master-detail-master-pane'
              : 'sidebar-master-detail-pane',
        ),
      );
      final handle = find.byType(AppVerticalSplitRatioHandle);
      final bar = find.byKey(const ValueKey('app-vertical-split-ratio-bar'));
      expect(handle, findsOneWidget);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(handle));
      await mouse.down(tester.getCenter(handle));
      await mouse.moveBy(const Offset(24, 0));
      await tester.pump();
      final before = tester.getSize(pane).width;
      await mouse.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getSize(pane).width - before, closeTo(60, 1));
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleActiveWidth);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleIdleWidth);
      expect(tester.takeException(), isNull);
      final detail = find.byKey(
        ValueKey(
          kind == ControlDemoKind.adaptiveMasterDetail
              ? 'standard-master-detail-detail-pane'
              : 'sidebar-master-detail-detail-pane',
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(pane).width / tester.getSize(detail).width,
        closeTo(1 / 6, .0001),
      );
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(pane).width / tester.getSize(detail).width,
        closeTo(6, .0001),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

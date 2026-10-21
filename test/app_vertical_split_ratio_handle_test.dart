import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets(
    'public vertical split ratio handle animates hover and follows drag 1:1',
    (tester) async {
      final oldStrategy = FocusManager.instance.highlightStrategy;
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => FocusManager.instance.highlightStrategy = oldStrategy);
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var ratio = 0.30;
      var endCount = 0;
      late StateSetter refresh;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                refresh = setState;
                return Center(
                  child: SizedBox(
                    height: 240,
                    child: AppVerticalSplitRatioHandle(
                      ratio: ratio,
                      availableExtent: 800,
                      minRatio: 0.20,
                      maxRatio: 0.80,
                      resetRatio: 0.30,
                      onRatioChanged: (value) {
                        ratio = value;
                        refresh(() {});
                      },
                      onChangeEnd: () => endCount += 1,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final handle = find.byKey(
        const ValueKey('app-vertical-split-ratio-handle'),
      );
      final bar = find.byKey(const ValueKey('app-vertical-split-ratio-bar'));
      expect(handle, findsOneWidget);
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleIdleWidth);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(0, 0));
      await mouse.moveTo(tester.getCenter(handle));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final midWidth = tester.getSize(bar).width;
      expect(
        midWidth,
        inExclusiveRange(
          appVerticalSplitRatioHandleIdleWidth,
          appVerticalSplitRatioHandleHoverWidth,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleHoverWidth);

      final drag = mouse;
      await drag.down(tester.getCenter(handle));
      await drag.moveBy(const Offset(24, 0));
      await tester.pump();
      final ratioAfterRecognition = ratio;
      await drag.moveBy(const Offset(80, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleActiveWidth);
      await drag.up();
      await tester.pumpAndSettle();
      expect(ratio - ratioAfterRecognition, closeTo(0.10, 0.005));
      expect(endCount, 1);

      // Letting go shrinks the bar straight away even while the cursor still
      // rests on it: pointer-driven focus stays reachable for the keyboard,
      // but it must not pin the bar in its wide drag state.
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleIdleWidth);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleActiveWidth);
      expect(endCount, 2);
      await drag.down(tester.getCenter(handle));
      await drag.moveBy(const Offset(24, 0));
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleIdleWidth);

      await mouse.moveTo(const Offset(0, 0));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleIdleWidth);
      await mouse.moveTo(tester.getCenter(handle));
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, appVerticalSplitRatioHandleHoverWidth);

      await tester.tap(handle);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(handle);
      await tester.pumpAndSettle();
      expect(ratio, closeTo(0.30, 0.0001));
      expect(endCount, 4);
      expect(tester.takeException(), isNull);
    },
  );

  for (final style in AppSplitRatioHandleStyle.values) {
    testWidgets(
      'route return clears restored focus and stationary mouse hover $style',
      (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        var ratio = .3;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Center(
                  child: SizedBox(
                    height: 240,
                    child: AppVerticalSplitRatioHandle(
                      style: style,
                      ratio: ratio,
                      availableExtent: 800,
                      onRatioChanged: (value) => setState(() => ratio = value),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final handle = find.byKey(
          const ValueKey('app-vertical-split-ratio-handle'),
        );
        final bar = find.byKey(const ValueKey('app-vertical-split-ratio-bar'));
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        final center = tester.getCenter(handle);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(center);
        await mouse.down(center);
        await mouse.moveBy(const Offset(24, 0));
        await tester.pump();
        await mouse.moveTo(center);
        await mouse.up();
        await tester.pumpAndSettle();
        expect(tester.getSize(bar).width, 4);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(tester.getSize(bar).width, 4);
        for (var visit = 0; visit < 2; visit++) {
          navigator.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const Scaffold(body: Center(child: Text('Detail'))),
            ),
          );
          await tester.pumpAndSettle();
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
          expect(tester.getSize(bar).width, 4);
        }
        await mouse.moveBy(const Offset(1, 0));
        await tester.pumpAndSettle();
        expect(
          tester.getSize(bar).width,
          style == AppSplitRatioHandleStyle.navigation ? 10 : 8,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        expect(ratio, closeTo(6 / 7, .00001));
        expect(
          tester.getSize(bar).width,
          style == AppSplitRatioHandleStyle.navigation ? 14 : 12,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pumpAndSettle();
        expect(ratio, closeTo(1 / 7, .00001));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final sidebar in [false, true]) {
    testWidgets(
      'actual ${sidebar ? "sidebar" : "standard"} panes reach 1:6 and 6:1',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var width = 360.0;
        const masterKey = ValueKey('ratio-master');
        const detailKey = ValueKey('ratio-detail');
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => sidebar
                    ? AppSidebarMasterDetailLayout(
                        sidebarWidth: width,
                        sidebarKey: masterKey,
                        detailKey: detailKey,
                        onSidebarWidthChanged: (value) =>
                            setState(() => width = value),
                        sidebar: const SizedBox.expand(),
                        detail: const SizedBox.expand(),
                        compactSidebarOpen: false,
                        onCompactSidebarChanged: (_) {},
                      )
                    : AppAdaptiveMasterDetailLayout(
                        masterWidth: width,
                        masterKey: masterKey,
                        detailKey: detailKey,
                        onMasterWidthChanged: (value) =>
                            setState(() => width = value),
                        master: const SizedBox.expand(),
                        detail: const SizedBox.expand(),
                      ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final handle = find.byKey(
          const ValueKey('app-vertical-split-ratio-handle'),
        );
        final drag = await tester.startGesture(tester.getCenter(handle));
        await drag.moveBy(const Offset(24, 0));
        await tester.pump();
        await drag.moveBy(const Offset(-2000, 0));
        await tester.pump();
        await drag.up();
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byKey(masterKey)).width /
              tester.getSize(find.byKey(detailKey)).width,
          closeTo(1 / 6, .0001),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pumpAndSettle();
        expect(
          tester.getSize(find.byKey(masterKey)).width /
              tester.getSize(find.byKey(detailKey)).width,
          closeTo(6, .0001),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('adaptive master-detail exposes the public ratio handle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var masterWidth = 360.0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: AppAdaptiveMasterDetailLayout(
              masterWidth: masterWidth,
              masterMinWidth: 300,
              masterMaxWidth: 500,
              onMasterWidthChanged: (value) =>
                  setState(() => masterWidth = value),
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final handle = find.byType(AppVerticalSplitRatioHandle);
    expect(handle, findsOneWidget);
    final master = tester.widget<AppAdaptiveMasterDetailLayout>(
      find.byType(AppAdaptiveMasterDetailLayout),
    );
    expect(master.onMasterWidthChanged, isNotNull);

    final drag = await tester.startGesture(
      tester.getCenter(
        find.byKey(const ValueKey('app-vertical-split-ratio-handle')),
      ),
    );
    await drag.moveBy(const Offset(24, 0));
    await tester.pump();
    final widthAfterRecognition = masterWidth;
    await drag.moveBy(const Offset(64, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(masterWidth - widthAfterRecognition, closeTo(64, 1.5));
    expect(tester.takeException(), isNull);
  });
}

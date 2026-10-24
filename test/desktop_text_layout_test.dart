import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

const _destinations = [
  AppDestination('组件', Icons.widgets_outlined, Icons.widgets),
  AppDestination('Pages', Icons.web_asset_outlined, Icons.web_asset),
  AppDestination('设置', Icons.settings_outlined, Icons.settings),
];

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double scale = 1,
  double dpr = 1,
}) async {
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = Size(1280 * dpr, 900 * dpr);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.create(
        seedColor: Colors.blue,
        brightness: Brightness.light,
        platform: TargetPlatform.windows,
      ),
      builder: (context, content) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: content!,
      ),
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final scale in [1.0, 2.25, 3.375]) {
    testWidgets('pane header fits title and subtitle at $scale', (
      tester,
    ) async {
      await _pump(
        tester,
        const Align(
          alignment: Alignment.topLeft,
          child: AppMasterDetailPaneHeader(
            title: '设置 / Settings',
            subtitle: '显示与文字大小',
          ),
        ),
        scale: scale,
      );
      final header = tester.getRect(find.byType(AppMasterDetailPaneHeader));
      final title = tester.getRect(find.text('设置 / Settings'));
      final subtitle = tester.getRect(find.text('显示与文字大小'));
      if (scale == 1) {
        expect(header.height, AppUiTokens.desktopPaneHeaderSubtitleHeight);
      }
      expect(title.top, greaterThanOrEqualTo(header.top + 4));
      expect(subtitle.bottom, lessThanOrEqualTo(header.bottom - 4));
      expect(tester.takeException(), isNull);
    });
  }

  for (final scale in [1.0, 1.5, 2.25, 3.375]) {
    testWidgets('navigation text, indicator and drag agree at $scale', (
      tester,
    ) async {
      final controller = AppAdaptiveNavigationController(initialIndex: 1);
      addTearDown(controller.dispose);
      await _pump(
        tester,
        AppAdaptiveNavigationBar(
          controller: controller,
          appTitle: '桌面应用',
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
        scale: scale,
      );
      final button = find.byKey(
        const ValueKey('app-navigation-destination-Pages'),
      );
      final row = tester.getRect(button);
      final label = tester.getRect(find.text('Pages'));
      if (scale == 1) {
        expect(row.height, AppUiTokens.desktopCompactRowMinHeight);
      }
      expect(
        label.height + AppDesktopDensity.navigationTextInset,
        lessThanOrEqualTo(row.height + .01),
      );
      final selection = find.byKey(
        const ValueKey('app-navigation-selection-surface'),
      );
      expect(tester.getRect(selection).top, closeTo(row.top + 2, .01));
      expect(tester.getSize(selection).height, closeTo(row.height - 4, .01));

      // Start near the enlarged indicator's bottom, outside its old 36dp bounds.
      final gesture = await tester.startGesture(
        Offset(row.center.dx, row.bottom - 5),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      await gesture.moveBy(Offset(0, row.height));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(controller.value, 2);
      final target = tester.getRect(
        find.byKey(const ValueKey('app-navigation-destination-设置')),
      );
      expect(tester.getRect(selection).top, closeTo(target.top + 2, .01));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('font change and icon-only navigation retain selection', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController(initialIndex: 2);
    addTearDown(controller.dispose);
    final nav = AppAdaptiveNavigationBar(
      controller: controller,
      destinations: _destinations,
      child: const SizedBox.expand(),
    );
    await _pump(tester, nav);
    await _pump(tester, nav, scale: 3.375, dpr: 2);
    final target = tester.getRect(
      find.byKey(const ValueKey('app-navigation-destination-设置')),
    );
    final selection = find.byKey(
      const ValueKey('app-navigation-selection-surface'),
    );
    expect(tester.getRect(selection).top, closeTo(target.top + 2, .01));
    tester.view.physicalSize = const Size(1600, 2800);
    await tester.pumpAndSettle();
    expect(controller.value, 2);
    expect(find.text('Pages'), findsNothing);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('app-navigation-destination-设置')))
          .height,
      AppUiTokens.desktopCompactRowMinHeight,
    );
    expect(tester.takeException(), isNull);
  });

  for (final dpr in [1.0, 2.0]) {
    testWidgets('text grid sizing is opt-in and independent of DPR $dpr', (
      tester,
    ) async {
      var enabled = false;
      late StateSetter update;
      AppResponsiveGridLayout? layout;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (_, setState) {
            update = setState;
            return AppResponsiveGrid(
              scaleWithText: enabled,
              itemCount: 3,
              itemSizingBuilder: (_, index) => index == 2
                  ? const AppResponsiveGridItemSizing(
                      minWidth: 200,
                      preferredWidth: 260,
                      maxWidth: 400,
                      aspectRatio: 16 / 9,
                    )
                  : const AppResponsiveGridItemSizing(
                      minWidth: 180,
                      preferredWidth: 210,
                      maxWidth: 260,
                      height: 112,
                    ),
              layoutBuilder: (_, measured, grid) {
                layout = measured;
                return grid;
              },
              itemBuilder: (_, index) => Text('Card $index'),
            );
          },
        ),
        scale: 2.25,
        dpr: dpr,
      );
      expect(layout!.itemRects.first.height, 112);
      update(() => enabled = true);
      await tester.pumpAndSettle();
      expect(layout!.itemRects.first.height, 252);
      expect(layout!.itemRects.first.width, inInclusiveRange(405, 585));
      expect(
        layout!.itemRects.last.width / layout!.itemRects.last.height,
        closeTo(16 / 9, .0001),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

final _destinations = List<AppDestination>.generate(
  14,
  (index) =>
      AppDestination('Section $index', Icons.folder_outlined, Icons.folder),
);

Future<void> _pumpShortDesktopNavigation(
  WidgetTester tester,
  AppAdaptiveNavigationController controller, {
  double scale = 3.375,
}) async {
  tester.view.physicalSize = const Size(1280, 270);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: AppAdaptiveNavigationBar(
        controller: controller,
        appTitle: 'Navigation',
        destinations: _destinations,
        child: const SizedBox.expand(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _row(int index) =>
    find.byKey(ValueKey('app-navigation-destination-Section $index'));

void _expectSelectedVisible(WidgetTester tester, int index) {
  final viewport = tester.getRect(find.byType(SingleChildScrollView));
  final row = tester.getRect(_row(index));
  expect(row.top, greaterThanOrEqualTo(viewport.top - .5));
  expect(row.bottom, lessThanOrEqualTo(viewport.bottom + .5));
}

void main() {
  testWidgets('wheel selects once per event and reveals all 14 scaled rows', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    await _pumpShortDesktopNavigation(tester, controller);

    expect(tester.getSize(_row(0)).height, greaterThan(36));
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    final pointer = TestPointer(10, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(
      pointer.hover(Offset(viewport.left + 32, viewport.top + 20)),
    );

    for (var index = 1; index < _destinations.length; index++) {
      final rowBefore = tester.getRect(_row(index));
      final overflow = rowBefore.top < viewport.top
          ? rowBefore.top - viewport.top
          : rowBefore.bottom > viewport.bottom
          ? rowBefore.bottom - viewport.bottom
          : 0.0;
      final expectedOffset = (scroll.offset + overflow)
          .clamp(
            scroll.position.minScrollExtent,
            scroll.position.maxScrollExtent,
          )
          .toDouble();
      await tester.sendEventToBinding(
        pointer.scroll(
          const Offset(0, AppAdaptiveNavigationBar.navigationWheelStep),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.value, index);
      expect(scroll.offset, closeTo(expectedOffset, .5));
      _expectSelectedVisible(tester, index);
    }

    expect(scroll.offset, greaterThan(0));
    await tester.sendEventToBinding(
      pointer.scroll(
        const Offset(0, AppAdaptiveNavigationBar.navigationWheelStep),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.value, _destinations.length - 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected indicator owns touch drag over scrollable rail', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    await _pumpShortDesktopNavigation(tester, controller);

    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    final selectedSurface = find.byKey(
      const ValueKey('app-navigation-selection-surface'),
    );
    final indicatorScale = find.byKey(
      const ValueKey('app-navigation-indicator-scale'),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(selectedSurface),
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    expect(
      tester.widget<TweenAnimationBuilder<double>>(indicatorScale).tween.end,
      AppAdaptiveNavigationBar.navigationIndicatorDragScale,
    );
    await gesture.moveBy(Offset(0, tester.getSize(_row(0)).height));
    await tester.pump();
    expect(controller.value, 1);
    expect(scroll.offset, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    _expectSelectedVisible(tester, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('touch scroll on other rows works and selection re-enters view', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    await _pumpShortDesktopNavigation(tester, controller);

    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;
    final gesture = await tester.startGesture(
      tester.getCenter(_row(1)),
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveBy(const Offset(0, -50));
    await gesture.moveBy(const Offset(0, -60));
    await tester.pump();
    expect(scroll.offset, greaterThan(0));
    expect(controller.value, 0);
    await gesture.up();
    await tester.pumpAndSettle();

    controller.select(12);
    await tester.pumpAndSettle();
    expect(controller.value, 12);
    _expectSelectedVisible(tester, 12);
    expect(tester.takeException(), isNull);
  });
}

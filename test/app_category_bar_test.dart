import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kLongPressTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets(
    'category underline touch long-presses, enlarges, drags live, and stays bounded',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) {
                      setState(() => selectedIndex = index);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final barWidth = tester
          .getSize(find.byKey(const ValueKey('app-category-wheel-listener')))
          .width;
      final selectedLabel = find.widgetWithText(Tab, 'Alpha');
      final gesture = await tester.startGesture(
        tester.getCenter(selectedLabel),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump();

      final indicator = find.byKey(
        const ValueKey('app-category-indicator-drag-region'),
      );
      final scale = find.byKey(const ValueKey('app-category-indicator-scale'));
      final surface = find.byKey(
        const ValueKey('app-category-indicator-surface'),
      );
      final scaleTransform = find.byKey(
        const ValueKey('app-category-indicator-scale-transform'),
      );
      final transform = find.byKey(
        const ValueKey('app-category-indicator-transform'),
      );
      double x() =>
          tester.widget<Transform>(transform).transform.getTranslation().x;
      double scaleTarget() =>
          tester.widget<TweenAnimationBuilder<double>>(scale).tween.end!;
      double renderedScale() => tester
          .widget<Transform>(scaleTransform)
          .transform
          .getMaxScaleOnAxis();
      double underlineHeight() => tester.getSize(surface).height;

      expect(indicator, findsNothing);
      expect(scale, findsNothing);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 40));
      expect(indicator, findsOneWidget);
      expect(scale, findsOneWidget);
      expect(scaleTarget(), AppCategoryBar.indicatorDragScale);
      // The temporary underline keeps the stock TabBarIndicatorSize.label
      // geometry: its width is exactly the measured label width.
      expect(
        tester.getSize(surface).width,
        tester.getSize(selectedLabel).width,
      );
      await tester.pump(const Duration(milliseconds: 160));
      expect(renderedScale(), greaterThan(1));
      expect(underlineHeight(), AppCategoryBar.indicatorDragThickness);

      await gesture.moveBy(const Offset(2000, 0));
      await tester.pump();
      expect(selectedIndex, 2);
      expect(
        x() + tester.getSize(indicator).width,
        lessThanOrEqualTo(barWidth),
      );

      await gesture.moveBy(const Offset(-4000, 0));
      await tester.pump();
      expect(selectedIndex, 0);
      expect(x(), greaterThanOrEqualTo(0));

      await gesture.up();
      await tester.pump();
      expect(scaleTarget(), 1);
      await tester.pumpAndSettle();
      expect(indicator, findsNothing);
      expect(
        tester
            .widget<TabBar>(find.byKey(const ValueKey('app-category-tab-bar')))
            .indicator,
        isNull,
      );
      expect(selectedIndex, 0);
    },
  );

  testWidgets(
    'category underline mouse-drags immediately from its text and underline',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) {
                      setState(() => selectedIndex = index);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final selectedLabel = find.widgetWithText(Tab, 'Alpha');
      final gesture = await tester.startGesture(
        tester.getCenter(selectedLabel),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();

      final scale = find.byKey(const ValueKey('app-category-indicator-scale'));
      final scaleTransform = find.byKey(
        const ValueKey('app-category-indicator-scale-transform'),
      );
      final indicator = find.byKey(
        const ValueKey('app-category-indicator-drag-region'),
      );
      // Pressing the selected slot enlarges the underline immediately, before
      // any pointer movement, so the drag affordance is visible while holding.
      expect(indicator, findsOneWidget);
      expect(
        tester.widget<TweenAnimationBuilder<double>>(scale).tween.end,
        AppCategoryBar.indicatorDragScale,
      );
      await gesture.moveBy(const Offset(1, 0));
      await tester.pump();
      expect(indicator, findsOneWidget);
      expect(
        tester.widget<TweenAnimationBuilder<double>>(scale).duration,
        AppCategoryBar.indicatorScaleDuration,
      );
      final tabBar = tester.widget<TabBar>(
        find.byKey(const ValueKey('app-category-tab-bar')),
      );
      expect(
        tabBar.controller!.animationDuration,
        AppCategoryBar.indicatorMoveDuration,
      );
      expect(
        tester.widget<TweenAnimationBuilder<double>>(scale).tween.end,
        AppCategoryBar.indicatorDragScale,
      );
      await tester.pump(AppCategoryBar.indicatorScaleDuration);
      expect(
        tester.widget<Transform>(scaleTransform).transform.getMaxScaleOnAxis(),
        closeTo(AppCategoryBar.indicatorDragScale, .001),
      );

      await gesture.moveBy(const Offset(2000, 0));
      await tester.pump();
      expect(selectedIndex, 2);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(selectedIndex, 2);

      final selectedRect = tester.getRect(find.widgetWithText(Tab, 'Gamma'));
      final underlineGesture = await tester.startGesture(
        Offset(selectedRect.center.dx, selectedRect.bottom - 1),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(indicator, findsOneWidget);
      expect(
        tester.widget<TweenAnimationBuilder<double>>(scale).tween.end,
        AppCategoryBar.indicatorDragScale,
      );

      await underlineGesture.moveBy(const Offset(-2000, 0));
      await tester.pump();
      expect(selectedIndex, 0);

      await underlineGesture.up();
      await tester.pumpAndSettle();
      expect(selectedIndex, 0);
    },
  );

  testWidgets(
    'category underline mouse drag uses PiliPlus elastic edge interpolation',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) =>
                        setState(() => selectedIndex = index),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final surfaceRect = tester.getRect(
        find.byKey(const ValueKey('app-category-wheel-listener')),
      );
      final alphaRect = tester.getRect(find.widgetWithText(Tab, 'Alpha'));
      final betaRect = tester.getRect(find.widgetWithText(Tab, 'Beta'));
      final alphaCenter = alphaRect.center.dx - surfaceRect.left;
      final betaCenter = betaRect.center.dx - surfaceRect.left;

      final gesture = await tester.startGesture(
        tester.getCenter(find.widgetWithText(Tab, 'Alpha')),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await gesture.moveBy(Offset((betaCenter - alphaCenter) * .7, 0));
      await tester.pump();

      final indicator = find.byKey(
        const ValueKey('app-category-indicator-drag-region'),
      );
      final transform = find.byKey(
        const ValueKey('app-category-indicator-transform'),
      );
      final left = tester
          .widget<Transform>(transform)
          .transform
          .getTranslation()
          .x;
      final width = tester.getSize(indicator).width;
      final startLeft = alphaRect.left - surfaceRect.left;
      final startRight = alphaRect.right - surfaceRect.left;
      final endLeft = betaRect.left - surfaceRect.left;
      final endRight = betaRect.right - surfaceRect.left;
      const progress = .7;
      final accelerate = 1 - math.cos(progress * math.pi / 2);
      final decelerate = math.sin(progress * math.pi / 2);

      expect(left, closeTo(startLeft + (endLeft - startLeft) * accelerate, .5));
      expect(
        left + width,
        closeTo(startRight + (endRight - startRight) * decelerate, .5),
      );
      expect(
        width,
        greaterThan(alphaRect.width),
        reason:
            'left=$left width=$width alphaCenter=$alphaCenter '
            'betaCenter=$betaCenter start=$startLeft..$startRight '
            'end=$endLeft..$endRight',
      );

      await gesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'category underline reverse drag swaps PiliPlus elastic edge lead',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) =>
                        setState(() => selectedIndex = index),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final surfaceRect = tester.getRect(
        find.byKey(const ValueKey('app-category-wheel-listener')),
      );
      final alphaRect = tester.getRect(find.widgetWithText(Tab, 'Alpha'));
      final betaRect = tester.getRect(find.widgetWithText(Tab, 'Beta'));
      final alphaCenter = alphaRect.center.dx - surfaceRect.left;
      final betaCenter = betaRect.center.dx - surfaceRect.left;

      final gesture = await tester.startGesture(
        tester.getCenter(find.widgetWithText(Tab, 'Beta')),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await gesture.moveBy(Offset((alphaCenter - betaCenter) * .7, 0));
      await tester.pump();

      final indicator = find.byKey(
        const ValueKey('app-category-indicator-drag-region'),
      );
      final transform = find.byKey(
        const ValueKey('app-category-indicator-transform'),
      );
      final left = tester
          .widget<Transform>(transform)
          .transform
          .getTranslation()
          .x;
      final width = tester.getSize(indicator).width;
      final startLeft = betaRect.left - surfaceRect.left;
      final startRight = betaRect.right - surfaceRect.left;
      final endLeft = alphaRect.left - surfaceRect.left;
      final endRight = alphaRect.right - surfaceRect.left;
      const progress = .7;
      final accelerate = 1 - math.cos(progress * math.pi / 2);
      final decelerate = math.sin(progress * math.pi / 2);

      expect(left, closeTo(startLeft + (endLeft - startLeft) * decelerate, .5));
      expect(
        left + width,
        closeTo(startRight + (endRight - startRight) * accelerate, .5),
      );
      expect(
        width,
        greaterThan(betaRect.width),
        reason:
            'left=$left width=$width start=$startLeft..$startRight '
            'end=$endLeft..$endRight',
      );
      expect(selectedIndex, 0);

      await gesture.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('category bar wheel steps through labels without wrapping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selectedIndex = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AppCategoryBar(
              labels: const ['One', 'Two', 'Three'],
              selectedIndex: selectedIndex,
              onSelected: (index) {
                setState(() => selectedIndex = index);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final listener = find.byKey(const ValueKey('app-category-wheel-listener'));
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(listener)));

    await tester.sendEventToBinding(
      pointer.scroll(const Offset(0, AppCategoryBar.wheelStep)),
    );
    await tester.pumpAndSettle();
    expect(selectedIndex, 1);

    await tester.sendEventToBinding(
      pointer.scroll(const Offset(0, -AppCategoryBar.wheelStep)),
    );
    await tester.pumpAndSettle();
    expect(selectedIndex, 0);

    await tester.sendEventToBinding(
      pointer.scroll(const Offset(0, -AppCategoryBar.wheelStep)),
    );
    await tester.pumpAndSettle();
    expect(selectedIndex, 0);
  });

  testWidgets(
    'category bar delegates PiliPlus elastic motion to stock TabBar',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) =>
                        setState(() => selectedIndex = index),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      TabBar tabBar() => tester.widget<TabBar>(
        find.byKey(const ValueKey('app-category-tab-bar')),
      );

      expect(tabBar().indicatorAnimation, TabIndicatorAnimation.elastic);
      expect(tabBar().indicatorSize, TabBarIndicatorSize.label);
      expect(tabBar().indicatorPadding, EdgeInsets.zero);
      expect(tabBar().indicatorWeight, AppCategoryBar.indicatorThickness);
      expect(tabBar().indicator, isNull);
      expect(tabBar().dividerHeight, 0);
      expect(
        tabBar().controller!.animationDuration,
        AppCategoryBar.indicatorMoveDuration,
      );

      final listener = find.byKey(
        const ValueKey('app-category-wheel-listener'),
      );
      final pointer = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(
        pointer.hover(tester.getCenter(listener)),
      );
      await tester.sendEventToBinding(
        pointer.scroll(const Offset(0, AppCategoryBar.wheelStep)),
      );
      await tester.pump();

      expect(selectedIndex, 1);
      expect(tabBar().controller!.index, 1);
      expect(tabBar().controller!.animation!.value, lessThan(1));
      expect(tabBar().indicator, isNull);
      expect(tabBar().indicatorAnimation, TabIndicatorAnimation.elastic);

      await tester.pumpAndSettle();
      expect(tabBar().controller!.animation!.value, 1);
    },
  );

  testWidgets('category bar tap keeps the stock elastic indicator path', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selectedIndex = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 520,
              child: StatefulBuilder(
                builder: (context, setState) => AppCategoryBar(
                  labels: const ['Alpha', 'Beta', 'Gamma'],
                  selectedIndex: selectedIndex,
                  onSelected: (index) => setState(() => selectedIndex = index),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tabBar = tester.widget<TabBar>(
      find.byKey(const ValueKey('app-category-tab-bar')),
    );
    await tester.tap(find.widgetWithText(Tab, 'Beta'));
    await tester.pump();

    expect(selectedIndex, 1);
    expect(tabBar.controller!.index, 1);
    expect(tabBar.controller!.animation!.value, lessThan(1));
    expect(tabBar.indicator, isNull);
    expect(
      find.byKey(const ValueKey('app-category-indicator-drag-region')),
      findsNothing,
    );

    await tester.pumpAndSettle();
    expect(tabBar.controller!.animation!.value, 1);
  });

  testWidgets(
    'category underline release follows PiliPlus elastic edge interpolation',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedIndex = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 520,
                child: StatefulBuilder(
                  builder: (context, setState) => AppCategoryBar(
                    labels: const ['Alpha', 'Beta', 'Gamma'],
                    selectedIndex: selectedIndex,
                    onSelected: (index) =>
                        setState(() => selectedIndex = index),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final wheelListener = find.byKey(
        const ValueKey('app-category-wheel-listener'),
      );
      final surfaceRect = tester.getRect(wheelListener);
      final alphaRect = tester.getRect(find.widgetWithText(Tab, 'Alpha'));
      final betaRect = tester.getRect(find.widgetWithText(Tab, 'Beta'));
      final alphaCenter = alphaRect.center.dx - surfaceRect.left;
      final betaCenter = betaRect.center.dx - surfaceRect.left;

      final gesture = await tester.startGesture(
        tester.getCenter(find.widgetWithText(Tab, 'Alpha')),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 40));
      await gesture.moveBy(Offset((betaCenter - alphaCenter) * .6, 0));
      await tester.pump();
      expect(selectedIndex, 1);

      final indicator = find.byKey(
        const ValueKey('app-category-indicator-drag-region'),
      );
      final transform = find.byKey(
        const ValueKey('app-category-indicator-transform'),
      );
      double left() =>
          tester.widget<Transform>(transform).transform.getTranslation().x;
      double width() => tester.getSize(indicator).width;

      final startLeft = left();
      final startRight = startLeft + width();
      final endLeft = betaCenter - betaRect.width / 2;
      final endRight = betaCenter + betaRect.width / 2;

      await gesture.up();
      await tester.pump();
      await tester.pump(AppCategoryBar.indicatorMoveDuration ~/ 2);

      final t = AppCategoryBar.indicatorMoveCurve.transform(.5);
      final accelerate = 1 - math.cos(t * math.pi / 2);
      final decelerate = math.sin(t * math.pi / 2);
      final expectedLeft = startLeft + (endLeft - startLeft) * accelerate;
      final expectedRight = startRight + (endRight - startRight) * decelerate;

      expect(left(), closeTo(expectedLeft, .5));
      expect(left() + width(), closeTo(expectedRight, .5));

      await tester.pumpAndSettle();
      expect(selectedIndex, 1);
      expect(indicator, findsNothing);
    },
  );
}

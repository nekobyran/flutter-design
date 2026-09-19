import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/motion/app_motion.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

const _destinations = <AppDestination>[
  AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
  AppDestination('页面', Icons.web_asset_outlined, Icons.web_asset_rounded),
  AppDestination('动画', Icons.animation_outlined, Icons.animation_rounded),
];

void main() {
  testWidgets('portrait and landscape share one navigation controller', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);

    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: const Color(0xFF6750A4),
            brightness: Brightness.light,
            transparentWindow: true,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpAt(const Size(480, 900));
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsNothing,
    );

    controller.select(2);
    await tester.pumpAndSettle();
    expect(controller.value, 2);

    await pumpAt(const Size(1200, 720));
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
      findsNothing,
    );
    expect(controller.value, 2);

    final semantics = tester.getSemantics(
      find.byKey(const ValueKey('app-navigation-destination-动画')),
    );
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
  });

  testWidgets(
    'landscape sidebar has header capsule navigation and tonal layer',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: const Color(0xFF6750A4),
            brightness: Brightness.dark,
            transparentWindow: true,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            appTitle: 'Luma UI Lab',
            appIcon: Icons.auto_awesome_rounded,
            quickActions: [
              AppNavigationQuickAction(
                label: '搜索控件',
                icon: Icons.search_rounded,
                onPressed: () {},
              ),
            ],
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('app-navigation-sidebar-header')),
        findsOneWidget,
      );
      expect(find.text('Luma UI Lab'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
      expect(
        find.byKey(const ValueKey('app-navigation-search')),
        findsOneWidget,
      );
      expect(find.text('搜索控件'), findsOneWidget);

      final sidebarFinder = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      final sidebar = tester.widget<Material>(sidebarFinder);
      final hierarchy = Theme.of(
        tester.element(sidebarFinder),
      ).extension<AppSurfaceHierarchy>();
      expect(sidebar.color, hierarchy?.navigationSurface);
      final shape = sidebar.shape! as RoundedRectangleBorder;
      final radius = shape.borderRadius.resolve(TextDirection.ltr);
      expect(radius.topLeft, Radius.zero);
      expect(radius.bottomLeft, Radius.zero);
      expect(radius.topRight.x, AppAdaptiveNavigationBar.sidebarRadius);
      expect(radius.bottomRight.x, AppAdaptiveNavigationBar.sidebarRadius);

      for (final destination in _destinations) {
        final row = find.byKey(
          ValueKey('app-navigation-destination-${destination.label}'),
        );
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text(destination.label)),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('highlight indicator moves with the shared emphasized curve', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final indicator = find.byKey(const ValueKey('app-navigation-indicator'));
    final initialTop = tester.getTopLeft(indicator).dy;
    final animated = tester.widget<AnimatedPositioned>(indicator);
    expect(animated.duration, AppMotionTokens.navigationIndicator.duration);
    expect(animated.curve, AppMotionTokens.navigationIndicator.curve);

    controller.select(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midTop = tester.getTopLeft(indicator).dy;
    expect(midTop, greaterThan(initialTop));
    expect(
      midTop,
      lessThan(initialTop + 2 * AppAdaptiveNavigationBar.navigationItemHeight),
    );

    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(indicator).dy,
      closeTo(
        initialTop + 2 * AppAdaptiveNavigationBar.navigationItemHeight,
        .01,
      ),
    );

    controller.select(0);
    await tester.pump();
    final reverseAnimated = tester.widget<AnimatedPositioned>(indicator);
    expect(
      reverseAnimated.duration,
      AppMotionTokens.navigationIndicator.reverseDuration,
    );
    expect(
      reverseAnimated.curve,
      AppMotionTokens.navigationIndicator.reverseCurve,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(indicator).dy, closeTo(initialTop, .01));
  });

  testWidgets('reduced motion settles indicator immediately and keeps focus', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppAdaptiveNavigationController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(1200, 720),
            disableAnimations: true,
          ),
          child: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            child: TextField(focusNode: focusNode),
          ),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    final indicator = find.byKey(const ValueKey('app-navigation-indicator'));
    final initialTop = tester.getTopLeft(indicator).dy;
    controller.select(1);
    await tester.pump();

    expect(
      tester.widget<AnimatedPositioned>(indicator).duration,
      Duration.zero,
    );
    expect(
      tester.getTopLeft(indicator).dy,
      closeTo(initialTop + AppAdaptiveNavigationBar.navigationItemHeight, .01),
    );
    expect(focusNode.hasFocus, isTrue);
  });
}

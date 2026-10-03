import 'dart:io';
import 'dart:math' as math;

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
  test('web always uses the desktop navigation form', () {
    for (final platform in TargetPlatform.values) {
      expect(
        AppAdaptiveNavigationBar.usesDesktopNavigation(
          isWeb: true,
          platform: platform,
        ),
        isTrue,
        reason: 'web must stay in desktop navigation on $platform',
      );
    }

    expect(
      AppAdaptiveNavigationBar.usesDesktopNavigation(
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
    expect(
      AppAdaptiveNavigationBar.usesDesktopNavigation(
        isWeb: false,
        platform: TargetPlatform.windows,
      ),
      isTrue,
    );
  });

  testWidgets('desktop sidebar hover uses a visible state layer', (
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
        theme: ThemeData(platform: TargetPlatform.windows),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();

    final firstDestination = find.byKey(
      const ValueKey('app-navigation-destination-控件'),
    );
    final ink = tester.widget<InkWell>(firstDestination);
    expect(
      ink.overlayColor?.resolve({WidgetState.hovered})?.a,
      closeTo(AppAdaptiveNavigationBar.navigationHoverOpacity, .001),
    );
    expect(
      ink.overlayColor?.resolve({WidgetState.focused})?.a,
      closeTo(AppAdaptiveNavigationBar.navigationFocusOpacity, .001),
    );
    expect(
      ink.overlayColor?.resolve({WidgetState.pressed})?.a,
      closeTo(AppAdaptiveNavigationBar.navigationPressedOpacity, .001),
    );
    expect(
      AppAdaptiveNavigationBar.navigationHoverOpacity,
      greaterThanOrEqualTo(.14),
    );
  });

  testWidgets('bottom navigation pages fade with horizontal direction', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          pages: const [Text('page-0'), Text('page-1'), Text('page-2')],
        ),
      ),
    );
    await tester.pump();

    Finder page(int index) =>
        find.byKey(ValueKey('app-navigation-page-$index'), skipOffstage: false);
    Finder offset(int index) => find.byKey(
      ValueKey('app-navigation-page-offset-$index'),
      skipOffstage: false,
    );
    double targetX(int index) => tester
        .widget<AnimatedContainer>(offset(index))
        .transform!
        .getTranslation()
        .x;

    expect(targetX(0), 0);
    expect(targetX(1), AppNavigationPageStack.travel);
    controller.select(1);
    await tester.pump();
    expect(targetX(0), -AppNavigationPageStack.travel);
    expect(targetX(1), 0);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(page(0)).opacity, 0);
    expect(tester.widget<AnimatedOpacity>(page(1)).opacity, 1);
  });

  testWidgets('sidebar navigation pages fade with vertical direction', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          pages: const [
            Text('sidebar-page-0'),
            Text('sidebar-page-1'),
            Text('sidebar-page-2'),
          ],
        ),
      ),
    );
    await tester.pump();

    Finder offset(int index) => find.byKey(
      ValueKey('app-navigation-page-offset-$index'),
      skipOffstage: false,
    );
    double targetY(int index) => tester
        .widget<AnimatedContainer>(offset(index))
        .transform!
        .getTranslation()
        .y;

    expect(targetY(0), 0);
    expect(targetY(1), AppNavigationPageStack.travel);
    controller.select(2);
    await tester.pump();
    expect(targetY(0), -AppNavigationPageStack.travel);
    expect(targetY(2), 0);
    await tester.pumpAndSettle();

    controller.select(1);
    await tester.pump();
    expect(targetY(1), 0);
    expect(targetY(2), AppNavigationPageStack.travel);
  });

  testWidgets('navigation page fade respects reduced motion', (tester) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            pages: const [
              Text('reduced-page-0'),
              Text('reduced-page-1'),
              Text('reduced-page-2'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    controller.select(1);
    await tester.pump();

    final first = find.byKey(
      const ValueKey('app-navigation-page-0'),
      skipOffstage: false,
    );
    final second = find.byKey(
      const ValueKey('app-navigation-page-1'),
      skipOffstage: false,
    );
    expect(tester.widget<AnimatedOpacity>(first).duration, Duration.zero);
    expect(tester.widget<AnimatedOpacity>(second).duration, Duration.zero);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('portrait and landscape share one navigation controller', (
    tester,
  ) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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

    await pumpAt(const Size(480, 900));
    final bottomFinder = find.byKey(
      const ValueKey('app-adaptive-navigation-bottom-bar'),
    );
    expect(bottomFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsNothing,
    );
    final bottom = tester.widget<NavigationBar>(bottomFinder);
    final portraitHierarchy = Theme.of(
      tester.element(bottomFinder),
    ).extension<AppSurfaceHierarchy>()!;
    final portraitScheme = Theme.of(tester.element(bottomFinder)).colorScheme;
    final portraitSelection = Color.alphaBlend(
      portraitHierarchy.navigationSelectionForeground.withValues(
        alpha: portraitScheme.brightness == Brightness.dark ? .14 : .10,
      ),
      portraitHierarchy.navigationSelectionSurface,
    );
    expect(bottom.backgroundColor, portraitHierarchy.navigationSurface);
    expect(bottom.indicatorColor, portraitSelection);
    expect(bottom.surfaceTintColor, Colors.transparent);
    expect(
      bottom.destinations.whereType<NavigationDestination>().length,
      _destinations.length,
    );
    expect(
      find.byKey(const ValueKey('app-navigation-bottom-acrylic-filter')),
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
    'desktop portrait and narrow layouts stay icon-only, then restore full sidebar state',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      final focusNode = FocusNode();
      final textController = TextEditingController(text: 'retained page input');
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      addTearDown(textController.dispose);

      Future<void> pumpAt(Size size) async {
        tester.view.physicalSize = size;
        await tester.pump();
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            platform: TargetPlatform.windows,
            useMaterial3: true,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            appTitle: 'Desktop app',
            appIcon: Icons.auto_awesome_rounded,
            quickActions: [
              AppNavigationQuickAction(
                label: 'Find tools',
                icon: Icons.search_rounded,
                onPressed: () {},
              ),
            ],
            child: TextField(
              key: const ValueKey('persistent-page-field'),
              controller: textController,
              focusNode: focusNode,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sidebar = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      final bottomBar = find.byKey(
        const ValueKey('app-adaptive-navigation-bottom-bar'),
      );
      expect(sidebar, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(sidebar).width,
        AppAdaptiveNavigationBar.sidebarIconOnlyWidth,
      );
      expect(find.text('Desktop app'), findsNothing);
      expect(find.text('Find tools'), findsNothing);
      expect(find.text('控件'), findsNothing);
      expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);

      final header = find.byKey(
        const ValueKey('app-navigation-sidebar-header'),
      );
      final appIcon = find.byKey(
        const ValueKey('app-navigation-sidebar-app-icon'),
      );
      expect(
        tester.getCenter(header).dx,
        closeTo(tester.getCenter(appIcon).dx, .01),
      );

      final indicatorTransform = find.byKey(
        const ValueKey('app-navigation-indicator-transform'),
      );
      double indicatorOffset() => tester
          .widget<Transform>(indicatorTransform)
          .transform
          .getTranslation()
          .y;

      controller.select(1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final offsetBeforeResize = indicatorOffset();
      expect(offsetBeforeResize, inExclusiveRange(0.0, 48.0));

      tester.view.physicalSize = const Size(900, 700);
      await tester.pump();
      expect(
        indicatorOffset(),
        inInclusiveRange(offsetBeforeResize - .001, 48.0),
      );
      await tester.pumpAndSettle();
      focusNode.requestFocus();
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await pumpAt(const Size(900, 700));
      expect(sidebar, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(sidebar).width,
        AppAdaptiveNavigationBar.sidebarIconOnlyWidth,
      );
      expect(find.text('Desktop app'), findsNothing);
      expect(controller.value, 1);
      expect(focusNode.hasFocus, isTrue);
      expect(textController.text, 'retained page input');

      await pumpAt(const Size(1400, 900));
      expect(sidebar, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(sidebar).width,
        AppAdaptiveNavigationBar.sidebarExpandedWidth,
      );
      expect(find.text('Desktop app'), findsOneWidget);
      expect(find.text('Find tools'), findsOneWidget);
      expect(find.text('页面'), findsOneWidget);
      expect(controller.value, 1);
      expect(focusNode.hasFocus, isTrue);
      expect(textController.text, 'retained page input');
      expect(
        tester
            .getSemantics(
              find.byKey(const ValueKey('app-navigation-destination-页面')),
            )
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
    },
  );

  testWidgets('desktop sidebar width animates in both directions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sidebar = find.byKey(
      const ValueKey('app-adaptive-navigation-sidebar'),
    );
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
    );

    tester.view.physicalSize = const Size(900, 900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final collapseWidth = tester.getSize(sidebar).width;
    expect(
      collapseWidth,
      lessThan(AppAdaptiveNavigationBar.sidebarExpandedWidth),
    );
    expect(
      collapseWidth,
      greaterThan(AppAdaptiveNavigationBar.sidebarIconOnlyWidth),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarIconOnlyWidth,
    );

    tester.view.physicalSize = const Size(1400, 900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final expandWidth = tester.getSize(sidebar).width;
    expect(
      expandWidth,
      greaterThan(AppAdaptiveNavigationBar.sidebarIconOnlyWidth),
    );
    expect(
      expandWidth,
      lessThan(AppAdaptiveNavigationBar.sidebarExpandedWidth),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
    );
  });

  testWidgets(
    'mobile landscape keeps the full legacy sidebar and portrait keeps the bottom bar',
    (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            platform: TargetPlatform.android,
            useMaterial3: true,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            appTitle: 'Mobile app',
            quickActions: [
              AppNavigationQuickAction(
                label: 'Find tools',
                icon: Icons.search_rounded,
                onPressed: () {},
              ),
            ],
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sidebar = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      final bottomBar = find.byKey(
        const ValueKey('app-adaptive-navigation-bottom-bar'),
      );
      expect(sidebar, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(sidebar).width,
        AppAdaptiveNavigationBar.sidebarCompactWidth,
      );
      expect(find.text('Mobile app'), findsOneWidget);
      expect(find.text('Find tools'), findsOneWidget);
      expect(find.text('控件'), findsOneWidget);

      controller.select(2);
      tester.view.physicalSize = const Size(480, 900);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(sidebar, findsNothing);
      expect(bottomBar, findsOneWidget);
      expect(controller.value, 2);
      expect(tester.widget<NavigationBar>(bottomBar).selectedIndex, 2);
    },
  );

  testWidgets(
    'landscape sidebar has header capsule navigation and shared tonal token',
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
      ).extension<AppSurfaceHierarchy>()!;
      final scheme = Theme.of(tester.element(sidebarFinder)).colorScheme;
      final emphasizedSelection = Color.alphaBlend(
        hierarchy.navigationSelectionForeground.withValues(
          alpha: scheme.brightness == Brightness.dark ? .14 : .10,
        ),
        hierarchy.navigationSelectionSurface,
      );
      expect(sidebar.color, Colors.transparent);
      final sidebarTint = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('app-navigation-acrylic-tint')),
      );
      expect(sidebarTint.color, hierarchy.navigationSurface);
      expect(sidebarTint.color.a, closeTo(.72, .001));
      expect(
        find.byKey(const ValueKey('app-navigation-acrylic-filter')),
        findsNothing,
      );

      final quickSurface = tester.widget<Material>(
        find.byKey(const ValueKey('app-navigation-quick-action-surface')),
      );
      expect(quickSurface.color, emphasizedSelection);
      expect(quickSurface.color, isNot(hierarchy.navigationSelectionSurface));
      final selectedSurface = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('app-navigation-selection-surface')),
      );
      final selectionDecoration = selectedSurface.decoration as BoxDecoration;
      expect(selectionDecoration.color, emphasizedSelection);
      expect(
        (selectionDecoration.border! as Border).top.color.a,
        closeTo(.24, .001),
      );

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

  testWidgets('sidebar title can be hidden and app icon remains centered', (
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
          showTitle: false,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-navigation-sidebar-title')),
      findsNothing,
    );
    final header = find.byKey(const ValueKey('app-navigation-sidebar-header'));
    final icon = find.byKey(const ValueKey('app-navigation-sidebar-app-icon'));
    expect(
      tester.getCenter(icon).dx,
      closeTo(tester.getCenter(header).dx, .01),
    );
  });

  testWidgets('highlight indicator uses paint-only emphasized motion', (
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
    final indicatorTransform = find.byKey(
      const ValueKey('app-navigation-indicator-transform'),
    );
    final initialTop = tester
        .widget<Transform>(indicatorTransform)
        .transform
        .getTranslation()
        .y;
    final animated = tester.widget<TweenAnimationBuilder<Offset>>(indicator);
    expect(animated.duration, AppMotionTokens.navigationIndicator.duration);
    expect(animated.curve, AppMotionTokens.navigationIndicator.curve);

    controller.select(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final midTop = tester
        .widget<Transform>(indicatorTransform)
        .transform
        .getTranslation()
        .y;
    expect(midTop, greaterThan(initialTop));
    expect(
      midTop,
      lessThan(initialTop + 2 * AppAdaptiveNavigationBar.navigationItemHeight),
    );

    await tester.pumpAndSettle();
    expect(
      tester.widget<Transform>(indicatorTransform).transform.getTranslation().y,
      closeTo(
        initialTop + 2 * AppAdaptiveNavigationBar.navigationItemHeight,
        .01,
      ),
    );

    controller.select(0);
    await tester.pump();
    final reverseAnimated = tester.widget<TweenAnimationBuilder<Offset>>(
      indicator,
    );
    expect(
      reverseAnimated.duration,
      AppMotionTokens.navigationIndicator.reverseDuration,
    );
    expect(
      reverseAnimated.curve,
      AppMotionTokens.navigationIndicator.reverseCurve,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Transform>(indicatorTransform).transform.getTranslation().y,
      closeTo(initialTop, .01),
    );
  });

  testWidgets(
    'retargeted highlight stays between current and target without overshoot',
    (tester) async {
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

      final transformFinder = find.byKey(
        const ValueKey('app-navigation-indicator-transform'),
      );
      double y() => tester
          .widget<Transform>(transformFinder)
          .transform
          .getTranslation()
          .y;

      final origin = y();
      controller.select(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));
      final outward = y();
      expect(outward, greaterThan(origin));
      expect(
        outward,
        lessThan(origin + 2 * AppAdaptiveNavigationBar.navigationItemHeight),
      );

      controller.select(1);
      await tester.pump();
      final target = origin + AppAdaptiveNavigationBar.navigationItemHeight;
      var previous = y();
      for (var frame = 0; frame < 30; frame += 1) {
        await tester.pump(const Duration(milliseconds: 8));
        final current = y();
        expect(
          current,
          inInclusiveRange(
            math.min(previous, target),
            math.max(previous, target),
          ),
        );
        previous = current;
      }
      await tester.pumpAndSettle();
      expect(y(), closeTo(target, .01));
    },
  );

  test('Kotlin Design keeps the shared adaptive navigation contract', () {
    final source = File(
      '../kotlin-design-template/project/kotlin-design-showcase/app/src/main/java/'
      'cc/nkbr/kotlindesign/showcase/ui/widgets/AppDesignControls.kt',
    ).readAsStringSync();

    for (final token in <String>[
      'Configuration.ORIENTATION_LANDSCAPE',
      'appTitle: String = "Luma UI Lab"',
      'quickActionLabel: String? = null',
      'APP_NAV_SIDEBAR_RADIUS_DP.dp',
      'FlutterDesignMotion.NavigationIndicatorMillis',
      'FlutterDesignMotion.NavigationIndicatorReverseMillis',
      'safeDrawingPadding()',
      'navigationBarsPadding()',
      'offset(y = indicatorOffset)',
      'contentDescription = destination.label',
      'stateDescription = if (selected)',
    ]) {
      expect(
        source,
        contains(token),
        reason: 'missing Kotlin parity token $token',
      );
    }

    final navigationSource = source.substring(
      source.indexOf('fun AppAdaptiveNavigationBar('),
      source.indexOf('fun AppAdaptiveMasterDetailLayout('),
    );
    expect(navigationSource, isNot(contains('border = BorderStroke(')));
  });

  test('Flutter skill asset keeps the desktop sidebar contract', () {
    final source = File(
      'skill-package/flutter-app-design/assets/widgets/'
      'adaptive_navigation_bar.dart',
    ).readAsStringSync();

    for (final token in <String>[
      'sidebarIconOnlyWidth = 72.0',
      'TargetPlatform.windows',
      'TargetPlatform.linux',
      'TargetPlatform.macOS',
      'desktopNavigation || media.orientation == Orientation.landscape',
      'isWeb: kIsWeb',
      'final currentWidth = constraints.maxWidth',
      'compact: compact',
      'width: currentWidth',
      'iconOnly: compact',
      'Tooltip(',
    ]) {
      expect(
        source,
        contains(token),
        reason: 'missing Flutter skill asset parity token $token',
      );
    }
    expect(source, isNot(contains('right: BorderSide(')));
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
    final indicatorTransform = find.byKey(
      const ValueKey('app-navigation-indicator-transform'),
    );
    final initialTop = tester
        .widget<Transform>(indicatorTransform)
        .transform
        .getTranslation()
        .y;
    controller.select(1);
    await tester.pump();

    expect(
      tester.widget<TweenAnimationBuilder<Offset>>(indicator).duration,
      Duration.zero,
    );
    expect(
      tester.widget<Transform>(indicatorTransform).transform.getTranslation().y,
      closeTo(initialTop + AppAdaptiveNavigationBar.navigationItemHeight, .01),
    );
    expect(focusNode.hasFocus, isTrue);
  });
}

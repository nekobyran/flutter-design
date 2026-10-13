import 'dart:io';
import 'dart:math' as math;

import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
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
  test('web navigation form follows the browser user agent', () {
    const desktopUa =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 Chrome/140.0 Safari/537.36';
    const mobileUa =
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) '
        'AppleWebKit/605.1.15 Version/18.6 Mobile/15E148 Safari/604.1';

    expect(
      AppAdaptiveNavigationBar.usesDesktopNavigation(
        isWeb: true,
        platform: TargetPlatform.android,
        webUserAgent: desktopUa,
      ),
      isTrue,
      reason:
          'desktop UA must use desktop navigation regardless of targetPlatform',
    );
    expect(
      AppAdaptiveNavigationBar.usesDesktopNavigation(
        isWeb: true,
        platform: TargetPlatform.windows,
        webUserAgent: mobileUa,
      ),
      isFalse,
      reason:
          'mobile UA must use mobile navigation regardless of targetPlatform',
    );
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
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          pages: const [
            ColoredBox(color: Colors.red, child: Text('page-0')),
            ColoredBox(color: Colors.green, child: Text('page-1')),
            ColoredBox(color: Colors.blue, child: Text('page-2')),
          ],
        ),
      ),
    );
    await tester.pump();

    Finder page(int index) =>
        find.byKey(ValueKey('app-navigation-page-$index'), skipOffstage: false);

    expect(find.text('page-0', skipOffstage: false), findsOneWidget);
    expect(find.text('page-1', skipOffstage: false), findsOneWidget);
    expect(find.text('page-2', skipOffstage: false), findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(page(0)).opacity, 1);
    expect(tester.widget<AnimatedOpacity>(page(1)).opacity, 0);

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
    await tester.pump(const Duration(milliseconds: 90));

    double renderedOpacity(int index) {
      final fade = find.descendant(
        of: page(index),
        matching: find.byType(FadeTransition),
      );
      return tester.widget<FadeTransition>(fade).opacity.value;
    }

    expect(renderedOpacity(0), inExclusiveRange(0, 1));
    expect(renderedOpacity(1), inExclusiveRange(0, 1));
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

    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsOneWidget,
    );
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
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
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
    expect(tester.widget<AnimatedOpacity>(first).opacity, 0);
    expect(tester.widget<AnimatedOpacity>(second).opacity, 1);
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
      expect(
        offsetBeforeResize,
        inExclusiveRange(0.0, AppAdaptiveNavigationBar.navigationItemHeight),
      );

      tester.view.physicalSize = const Size(900, 700);
      await tester.pump();
      expect(
        indicatorOffset(),
        inInclusiveRange(
          offsetBeforeResize - .001,
          AppAdaptiveNavigationBar.navigationItemHeight,
        ),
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
    'mobile bottom bar rotates into the rail while the rail wipes open',
    (tester) async {
      tester.view.physicalSize = const Size(480, 900);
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
            pages: const [
              Text('rotating-page-0'),
              Text('rotating-page-1'),
              Text('rotating-page-2'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      const rotationKey = ValueKey('app-navigation-mobile-rotation');
      final bottomBar = find.byKey(
        const ValueKey('app-adaptive-navigation-bottom-bar'),
      );
      final sidebar = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      expect(bottomBar, findsOneWidget);
      expect(sidebar, findsNothing);
      expect(find.byKey(rotationKey), findsNothing);

      tester.view.physicalSize = const Size(900, 500);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));

      final rotating = find.byKey(rotationKey);
      expect(rotating, findsOneWidget);
      final matrix = tester.widget<Transform>(rotating).transform;
      final angle = math.atan2(matrix.storage[1], matrix.storage[0]);
      expect(
        angle,
        lessThan(0),
        reason: 'the bar swings counter-clockwise into the rail edge',
      );
      expect(
        angle,
        greaterThan(-math.pi / 2),
        reason: 'the hand-over is still mid-flight',
      );

      // The hand-over keeps one page tree: the pages are not re-mounted per
      // presentation, so page state survives the switch.
      expect(
        find.byKey(
          const ValueKey('app-navigation-page-0'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );

      await tester.pumpAndSettle();
      expect(find.byKey(rotationKey), findsNothing);
      expect(sidebar, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(sidebar).width,
        AppAdaptiveNavigationBar.sidebarCompactWidth,
      );
    },
  );

  testWidgets('mobile rail rotates back into the bottom bar when it narrows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android, useMaterial3: true),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const rotationKey = ValueKey('app-navigation-mobile-rotation');
    final bottomBar = find.byKey(
      const ValueKey('app-adaptive-navigation-bottom-bar'),
    );
    final sidebar = find.byKey(
      const ValueKey('app-adaptive-navigation-sidebar'),
    );
    expect(sidebar, findsOneWidget);
    expect(bottomBar, findsNothing);

    tester.view.physicalSize = const Size(480, 900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));

    final matrix = tester.widget<Transform>(find.byKey(rotationKey)).transform;
    final angle = math.atan2(matrix.storage[1], matrix.storage[0]);
    expect(
      angle,
      greaterThan(-math.pi / 2),
      reason: 'the bar enters from the rail edge rather than popping in',
    );
    expect(angle, lessThan(0), reason: 'the incoming bar is still rotating');

    await tester.pumpAndSettle();
    expect(find.byKey(rotationKey), findsNothing);
    expect(bottomBar, findsOneWidget);
    expect(sidebar, findsNothing);
    expect(tester.widget<NavigationBar>(bottomBar).selectedIndex, 0);
  });

  testWidgets(
    'mobile hand-over settles in the same frame with reduced motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      addTearDown(controller.dispose);

      Future<void> pumpAt(Size size) async {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              platform: TargetPlatform.android,
              useMaterial3: true,
            ),
            home: MediaQuery(
              data: MediaQueryData(size: size, disableAnimations: true),
              child: AppAdaptiveNavigationBar(
                controller: controller,
                destinations: _destinations,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
      }

      await pumpAt(const Size(480, 900));
      await tester.pump();

      await pumpAt(const Size(900, 500));
      await tester.pump();

      expect(
        find.byKey(const ValueKey('app-navigation-mobile-rotation')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
        findsNothing,
      );
      expect(tester.binding.transientCallbackCount, 0);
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
        final ink = tester.widget<InkWell>(row);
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

  testWidgets(
    'desktop highlight drags live, scales, and stays inside the rail',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            platform: TargetPlatform.windows,
            useMaterial3: true,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: _destinations,
            pages: const [
              Text('drag-page-0'),
              Text('drag-page-1'),
              Text('drag-page-2'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      final surface = find.byKey(
        const ValueKey('app-navigation-selection-surface'),
      );
      final scale = find.byKey(
        const ValueKey('app-navigation-indicator-scale'),
      );
      final transform = find.byKey(
        const ValueKey('app-navigation-indicator-transform'),
      );
      double y() =>
          tester.widget<Transform>(transform).transform.getTranslation().y;
      double scaleTarget() =>
          tester.widget<TweenAnimationBuilder<double>>(scale).tween.end!;

      expect(y(), 0);
      expect(scaleTarget(), 1);

      final gesture = await tester.startGesture(tester.getCenter(surface));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      expect(
        scaleTarget(),
        AppAdaptiveNavigationBar.navigationIndicatorDragScale,
      );

      await gesture.moveBy(
        const Offset(0, 2 * AppAdaptiveNavigationBar.navigationItemHeight),
      );
      await tester.pump();
      expect(controller.value, 2);
      expect(find.text('drag-page-2'), findsOneWidget);
      expect(
        y(),
        closeTo(2 * AppAdaptiveNavigationBar.navigationItemHeight, .01),
      );

      await gesture.up();
      await tester.pump();
      expect(scaleTarget(), 1);
      await tester.pumpAndSettle();
      expect(
        y(),
        closeTo(2 * AppAdaptiveNavigationBar.navigationItemHeight, .01),
      );

      final upward = await tester.startGesture(tester.getCenter(surface));
      await upward.moveBy(const Offset(0, -30));
      await upward.moveBy(const Offset(0, -2000));
      await tester.pump();
      expect(y(), 0);
      expect(controller.value, 0);
      await upward.up();
      await tester.pumpAndSettle();

      final downward = await tester.startGesture(tester.getCenter(surface));
      await downward.moveBy(const Offset(0, 30));
      await downward.moveBy(const Offset(0, 2000));
      await tester.pump();
      expect(
        y(),
        closeTo(2 * AppAdaptiveNavigationBar.navigationItemHeight, .01),
      );
      expect(controller.value, 2);
      await downward.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets('desktop highlight enlarges on press and hold without dragging', (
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
        theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          pages: const [
            Text('hold-page-0'),
            Text('hold-page-1'),
            Text('hold-page-2'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final surface = find.byKey(
      const ValueKey('app-navigation-selection-surface'),
    );
    final scale = find.byKey(const ValueKey('app-navigation-indicator-scale'));
    double scaleTarget() =>
        tester.widget<TweenAnimationBuilder<double>>(scale).tween.end!;

    expect(scaleTarget(), 1);
    final gesture = await tester.startGesture(tester.getCenter(surface));
    await tester.pump(const Duration(milliseconds: 180));
    expect(
      scaleTarget(),
      AppAdaptiveNavigationBar.navigationIndicatorDragScale,
    );

    await gesture.up();
    await tester.pump();
    expect(scaleTarget(), 1);
    await tester.pumpAndSettle();
    expect(controller.value, 0);
  });

  testWidgets('desktop navigation wheel steps through destinations', (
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
        theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: _destinations,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final region = find.byKey(const ValueKey('app-navigation-wheel-listener'));
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(tester.getCenter(region)));

    await tester.sendEventToBinding(
      pointer.scroll(
        const Offset(0, AppAdaptiveNavigationBar.navigationWheelStep),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.value, 1);

    await tester.sendEventToBinding(
      pointer.scroll(
        const Offset(0, -AppAdaptiveNavigationBar.navigationWheelStep),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.value, 0);

    await tester.sendEventToBinding(
      pointer.scroll(
        const Offset(0, -AppAdaptiveNavigationBar.navigationWheelStep),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.value, 0);
  });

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
      'fun AppNavigationPageStack(',
      'pages: List<@Composable () -> Unit>',
      'FlutterDesignMotion.NavigationContentMillis',
      'rememberSaveableStateHolder()',
      'app-navigation-page-crossfade',
      'safeDrawingPadding()',
      'navigationBarsPadding()',
      'offset(y = indicatorOffset)',
      'contentDescription = destination.label',
      'stateDescription = if (selected)',
      // The phone hand-over mirrors the Flutter shell: one mounted tree, the bar
      // swings up around its bottom-left corner, the rail wipes open on the same
      // value, and the reserved bottom band shrinks only as far as that value.
      'app-navigation-mobile-handover',
      'FlutterDesignMotion.SidebarOpenMillis',
      'FlutterDesignMotion.SidebarCloseMillis',
      'transformOrigin = TransformOrigin(0f, 1f)',
      'rotationZ = -90f * handover',
    ]) {
      expect(
        source,
        contains(token),
        reason: 'missing Kotlin parity token $token',
      );
    }

    // Values, not just token names: the Kotlin showcase has to carry the same
    // desktop density as the Flutter shell, so each constant is checked against
    // the Flutter token it mirrors instead of a hand-copied literal.
    final parity = <String, int>{
      'APP_NAV_SIDEBAR_COMPACT_WIDTH_DP': AppAdaptiveNavigationBar
          .sidebarCompactWidth
          .round(),
      'APP_NAV_SIDEBAR_EXPANDED_WIDTH_DP': AppAdaptiveNavigationBar
          .sidebarExpandedWidth
          .round(),
      'APP_NAV_SIDEBAR_RADIUS_DP': AppAdaptiveNavigationBar.sidebarRadius
          .round(),
      'APP_NAV_ITEM_HEIGHT_DP': AppAdaptiveNavigationBar.navigationItemHeight
          .round(),
      'APP_NAV_ICON_DP': AppAdaptiveNavigationBar.navigationIconSize.round(),
      'APP_NAV_ITEM_RADIUS_DP': AppAdaptiveNavigationBar.navigationItemRadius
          .round(),
    };
    for (final entry in parity.entries) {
      expect(
        source,
        contains('const val ${entry.key} = ${entry.value}'),
        reason:
            'Kotlin ${entry.key} must mirror the Flutter desktop density token',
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
      'skill-package/flutter-app-design/assets/shared/widgets/'
      'adaptive_navigation_bar.dart',
    ).readAsStringSync();

    for (final token in <String>[
      'AppUiTokens.desktopSidebarCompactWidth',
      'AppUiTokens.desktopSidebarExpandedWidth',
      'AppUiTokens.desktopSidebarIconOnlyWidth',
      'AppUiTokens.desktopSurfaceRadius',
      'AppUiTokens.desktopItemMinHeight',
      'navigationIndicatorDragScale = 1.08',
      'navigationWheelStep = 24.0',
      "import '../platform/app_platform_profile.dart';",
      'static bool usesDesktopNavigation',
      'AppPlatformProfile.usesDesktopLayout',
      'webUserAgent: webUserAgent',
      'isWeb: kIsWeb',
      'desktopNavigation || media.orientation == Orientation.landscape',
      'final resolvedWidth = _resolveWidth(available)',
      'final width = resolvedWidth * progress',
      'compact: compact',
      'width: width',
      'iconOnly: compact',
      'app-navigation-mobile-rotation',
      'alignment: Alignment.bottomLeft',
      'app-navigation-indicator-drag-region',
      'app-navigation-wheel-listener',
      'SpringSimulation(',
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

  testWidgets('desktop sidebar drag handle resizes within the package band', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    double? reported;
    await tester.pumpWidget(
      MaterialApp(
        home: AppAdaptiveNavigationBar(
          destinations: const [
            AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
            AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
            AppDestination(
              '设置',
              Icons.settings_outlined,
              Icons.settings_rounded,
            ),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          sidebarResizable: true,
          onSidebarWidthChanged: (value) => reported = value,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sidebar = find.byKey(
      const ValueKey('app-navigation-sidebar-width-animation'),
    );
    final handle = find.byKey(
      const ValueKey('app-navigation-sidebar-ratio-handle'),
    );
    expect(handle, findsOneWidget);
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarCompactWidth,
    );

    await tester.drag(handle, const Offset(60, 0));
    await tester.pumpAndSettle();
    final widened = tester.getSize(sidebar).width;
    expect(widened, greaterThan(AppAdaptiveNavigationBar.sidebarCompactWidth));
    expect(
      widened,
      lessThanOrEqualTo(AppAdaptiveNavigationBar.sidebarResizableMaxWidth),
    );
    expect(reported, isNotNull);

    await tester.drag(handle, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarResizableMinWidth,
    );

    await tester.drag(handle, const Offset(2000, 0));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarResizableMaxWidth,
    );
  });
}

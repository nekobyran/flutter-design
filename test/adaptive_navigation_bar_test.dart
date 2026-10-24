import 'dart:io';
import 'dart:math' as math;

import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_vertical_split_ratio_handle.dart';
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

  test('mobile landscape rail follows the platform profile', () {
    const desktopUa =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 Chrome/140.0 Safari/537.36';
    const mobileUa =
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) '
        'AppleWebKit/605.1.15 Version/18.6 Mobile/15E148 Safari/604.1';

    expect(
      AppAdaptiveNavigationBar.usesMobileRail(
        isWeb: true,
        platform: TargetPlatform.android,
        webUserAgent: mobileUa,
        orientation: Orientation.landscape,
      ),
      isTrue,
      reason: 'a mobile Web user agent keeps mobile navigation in landscape',
    );
    expect(
      AppAdaptiveNavigationBar.usesMobileRail(
        isWeb: true,
        platform: TargetPlatform.windows,
        webUserAgent: desktopUa,
        orientation: Orientation.landscape,
      ),
      isFalse,
      reason: 'a desktop Web user agent keeps the desktop sidebar',
    );
    expect(
      AppAdaptiveNavigationBar.usesMobileRail(
        isWeb: false,
        platform: TargetPlatform.android,
        orientation: Orientation.landscape,
      ),
      isTrue,
    );
    expect(
      AppAdaptiveNavigationBar.usesMobileRail(
        isWeb: false,
        platform: TargetPlatform.android,
        orientation: Orientation.portrait,
      ),
      isFalse,
    );
    expect(
      AppAdaptiveNavigationBar.usesMobileRail(
        isWeb: false,
        platform: TargetPlatform.windows,
        orientation: Orientation.landscape,
      ),
      isFalse,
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

  testWidgets('mobile portrait and landscape share one navigation controller', (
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
            platform: TargetPlatform.android,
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
    final railFinder = find.byKey(
      const ValueKey('app-adaptive-navigation-mobile-rail'),
    );
    expect(railFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
      findsNothing,
    );
    expect(controller.value, 2);
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      2,
    );
    expect(
      tester.getSize(railFinder).width,
      AppAdaptiveNavigationBar.mobileRailWidth,
    );

    await tester.tap(find.text('控件').last);
    await tester.pumpAndSettle();
    expect(controller.value, 0);

    await pumpAt(const Size(480, 900));
    final bottomAfterRotation = find.byKey(
      const ValueKey('app-adaptive-navigation-bottom-bar'),
    );
    expect(bottomAfterRotation, findsOneWidget);
    expect(tester.widget<NavigationBar>(bottomAfterRotation).selectedIndex, 0);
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
    'mobile portrait bottom bar becomes a centered destination rail in landscape',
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

      final rail = find.byKey(
        const ValueKey('app-adaptive-navigation-mobile-rail'),
      );
      final bottomBar = find.byKey(
        const ValueKey('app-adaptive-navigation-bottom-bar'),
      );
      final sidebar = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      expect(bottomBar, findsOneWidget);
      expect(rail, findsNothing);
      expect(sidebar, findsNothing);
      final portraitBar = tester.widget<NavigationBar>(bottomBar);

      controller.select(1);
      tester.view.physicalSize = const Size(900, 500);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(rail, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(sidebar, findsNothing);
      expect(find.text('Mobile app'), findsNothing);
      expect(find.text('Find tools'), findsNothing);
      final navigationRail = tester.widget<NavigationRail>(
        find.byType(NavigationRail),
      );
      expect(navigationRail.selectedIndex, 1);
      expect(navigationRail.groupAlignment, 0);
      expect(navigationRail.destinations.length, _destinations.length);
      expect(navigationRail.labelType, NavigationRailLabelType.all);
      expect(navigationRail.indicatorColor, portraitBar.indicatorColor);
      expect(
        navigationRail.selectedIconTheme?.color,
        Theme.of(tester.element(rail)).colorScheme.onSecondaryContainer,
      );
      expect(
        find.byKey(const ValueKey('app-navigation-sidebar-ratio-handle')),
        findsNothing,
      );
      expect(
        tester.getSize(rail).width,
        AppAdaptiveNavigationBar.mobileRailWidth,
      );

      await tester.tap(find.text('动画').last);
      await tester.pumpAndSettle();
      expect(controller.value, 2);

      tester.view.physicalSize = const Size(480, 900);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(rail, findsNothing);
      expect(bottomBar, findsOneWidget);
      expect(controller.value, 2);
      expect(tester.widget<NavigationBar>(bottomBar).selectedIndex, 2);
    },
  );

  testWidgets(
    'mobile landscape rail scrolls a short viewport with five destinations',
    (tester) async {
      const size = Size(800, 360);
      const insets = EdgeInsets.only(top: 24, bottom: 24);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppAdaptiveNavigationController();
      addTearDown(controller.dispose);
      const labels = ['首页', '控件', '页面', '动画', '规则'];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            platform: TargetPlatform.android,
            useMaterial3: true,
          ),
          home: MediaQuery(
            data: const MediaQueryData(
              size: size,
              padding: insets,
              textScaler: TextScaler.linear(2),
            ),
            child: AppAdaptiveNavigationBar(
              controller: controller,
              destinations: [
                for (final label in labels)
                  AppDestination(
                    label,
                    Icons.circle_outlined,
                    Icons.circle_rounded,
                  ),
              ],
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rail = find.byKey(
        const ValueKey('app-adaptive-navigation-mobile-rail'),
      );
      expect(rail, findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(
        tester.getRect(find.text('首页')).top,
        greaterThanOrEqualTo(insets.top - .5),
      );
      expect(find.text('规则').hitTestable(), findsNothing);

      await tester.dragUntilVisible(
        find.text('规则'),
        rail,
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('规则')).bottom,
        lessThanOrEqualTo(size.height - insets.bottom + .5),
      );

      await tester.tap(find.text('规则'));
      await tester.pumpAndSettle();
      expect(controller.value, labels.length - 1);
    },
  );

  testWidgets('desktop landscape keeps desktop sidebar semantics', (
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
          appTitle: 'Desktop app',
          quickActions: [
            AppNavigationQuickAction(
              label: 'Desktop action',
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
    final rail = find.byKey(
      const ValueKey('app-adaptive-navigation-mobile-rail'),
    );
    final bottomBar = find.byKey(
      const ValueKey('app-adaptive-navigation-bottom-bar'),
    );
    expect(sidebar, findsOneWidget);
    expect(rail, findsNothing);
    expect(bottomBar, findsNothing);
    expect(find.text('Desktop app'), findsOneWidget);
    expect(find.text('Desktop action'), findsOneWidget);

    tester.view.physicalSize = const Size(700, 1200);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(sidebar, findsOneWidget);
    expect(rail, findsNothing);
    expect(bottomBar, findsNothing);
  });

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
      final rail = find.byKey(
        const ValueKey('app-adaptive-navigation-mobile-rail'),
      );
      expect(bottomBar, findsOneWidget);
      expect(rail, findsNothing);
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
      expect(rail, findsOneWidget);
      expect(bottomBar, findsNothing);
      expect(
        tester.getSize(rail).width,
        AppAdaptiveNavigationBar.mobileRailWidth,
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
    final rail = find.byKey(
      const ValueKey('app-adaptive-navigation-mobile-rail'),
    );
    expect(rail, findsOneWidget);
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
    expect(rail, findsNothing);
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
        find.byKey(const ValueKey('app-adaptive-navigation-mobile-rail')),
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
    'desktop sidebar has header capsule navigation and shared tonal token',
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
            platform: TargetPlatform.windows,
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
      expect(quickSurface.color, hierarchy.navigationSelectionSurface);
      final selectedSurface = tester.widget<DecoratedBox>(
        find.byKey(const ValueKey('app-navigation-selection-surface')),
      );
      final selectionDecoration = selectedSurface.decoration as BoxDecoration;
      expect(selectionDecoration.color, hierarchy.navigationSelectionSurface);
      expect(selectionDecoration.border, isNull);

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
          platform: TargetPlatform.windows,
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
          theme: ThemeData(
            platform: TargetPlatform.windows,
            useMaterial3: true,
          ),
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

      final rowHeight = tester
          .getSize(find.byKey(const ValueKey('app-navigation-destination-控件')))
          .height;
      final origin = y();
      controller.select(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));
      final outward = y();
      expect(outward, greaterThan(origin));
      expect(outward, lessThan(origin + 2 * rowHeight));

      controller.select(1);
      await tester.pump();
      final target = origin + rowHeight;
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

      // This test uses a plain ThemeData, so the row measures its own label
      // instead of taking the compact AppTheme height.
      final rowHeight = tester
          .getSize(find.byKey(const ValueKey('app-navigation-destination-控件')))
          .height;
      final gesture = await tester.startGesture(tester.getCenter(surface));
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump();
      expect(
        scaleTarget(),
        AppAdaptiveNavigationBar.navigationIndicatorDragScale,
      );

      await gesture.moveBy(Offset(0, 2 * rowHeight));
      await tester.pump();
      expect(controller.value, 2);
      expect(find.text('drag-page-2'), findsOneWidget);
      expect(y(), closeTo(2 * rowHeight, .01));

      await gesture.up();
      await tester.pump();
      expect(scaleTarget(), 1);
      await tester.pumpAndSettle();
      expect(y(), closeTo(2 * rowHeight, .01));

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
      expect(y(), closeTo(2 * rowHeight, .01));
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
      'navigationIndicatorDragScale = 1.08',
      'navigationWheelStep = 24.0',
      "import '../platform/app_platform_profile.dart';",
      'static bool usesDesktopNavigation',
      'AppPlatformProfile.usesDesktopLayout',
      'webUserAgent: webUserAgent',
      'isWeb: kIsWeb',
      'static bool usesMobileRail',
      'desktopNavigation || mobileRail',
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
    expect(
      source,
      contains('AppUiTokens.desktopCompactRowMinHeight'),
      reason: 'the mirrored asset uses the compact desktop row token',
    );
    expect(
      source,
      contains('AppDesktopDensity.navigationTextInset'),
      reason: 'the mirrored asset grows rows from the measured label height',
    );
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
        theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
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
    final rowHeight = tester
        .getSize(find.byKey(const ValueKey('app-navigation-destination-控件')))
        .height;
    final initialTop = tester
        .widget<Transform>(indicatorTransform)
        .transform
        .getTranslation()
        .y;
    controller.select(1);
    await tester.pump();

    expect(
      indicator,
      findsNothing,
      reason: 'desktop navigation drags its own indicator instead',
    );
    expect(
      tester.widget<Transform>(indicatorTransform).transform.getTranslation().y,
      closeTo(initialTop + rowHeight, .01),
    );
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('desktop sidebar drag handle resizes within the package band', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    double? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows, useMaterial3: true),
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
    final resize = tester.widget<AppVerticalSplitRatioHandle>(handle);
    expect(resize.style, AppSplitRatioHandleStyle.navigation);
    expect(
      find.byKey(const ValueKey('app-navigation-resize-grip')),
      findsOneWidget,
    );
    expect(AppAdaptiveNavigationBar.sidebarResizableMinWidth, 160);
    expect(AppAdaptiveNavigationBar.sidebarResizableMaxWidth, 480);
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
    );

    await tester.drag(handle, const Offset(60, 0));
    await tester.pumpAndSettle();
    final widened = tester.getSize(sidebar).width;
    expect(widened, greaterThan(AppAdaptiveNavigationBar.sidebarExpandedWidth));
    expect(
      widened,
      lessThanOrEqualTo(AppAdaptiveNavigationBar.sidebarResizableMaxWidth),
    );
    expect(reported, isNotNull);
    expect(
      tester
          .getSize(find.byKey(const ValueKey('app-vertical-split-ratio-bar')))
          .width,
      4,
    );
    expect(tester.takeException(), isNull);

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

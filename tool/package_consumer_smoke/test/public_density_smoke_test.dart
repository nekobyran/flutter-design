import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

/// The desktop density treatment is part of the package's public contract: a
/// consumer has to be able to read the tokens, reuse the layout resolvers, and
/// get role typography from `AppTheme.create` without reaching into `src/`.
/// Every assertion below imports the barrel only.
void main() {
  test('desktop density and window metrics are public tokens', () {
    expect(
      AppUiTokens.desktopPlatforms,
      containsAll(<TargetPlatform>[
        TargetPlatform.windows,
        TargetPlatform.linux,
        TargetPlatform.macOS,
      ]),
    );
    expect(AppUiTokens.windowsMinimumWidth, 720);
    expect(AppUiTokens.windowsMinimumHeight, 560);
    expect(AppUiTokens.windowsTitleBarHeight, 32);
    expect(AppUiTokens.windowsDefaultWidth, greaterThan(0));
    expect(AppUiTokens.windowsDefaultHeight, greaterThan(0));
  });

  test('web UA platform semantics are reusable from the package barrel', () {
    const desktopUa =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 Chrome/140.0 Safari/537.36';
    const mobileUa =
        'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) '
        'AppleWebKit/605.1.15 Version/18.6 Mobile/15E148 Safari/604.1';

    expect(
      AppPlatformProfile.usesDesktopLayout(
        isWeb: true,
        platform: TargetPlatform.android,
        webUserAgent: desktopUa,
      ),
      isTrue,
    );
    expect(
      AppTheme.usesDesktopDensity(
        isWeb: true,
        platform: TargetPlatform.windows,
        webUserAgent: mobileUa,
      ),
      isFalse,
    );
  });
  test('the desktop theme trims density and the type ramp together', () {
    const seed = Color(0xFF6750A4);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    final desktop = AppTheme.create(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final localized = ThemeData.localize(
      desktop,
      desktop.typography.geometryThemeFor(ScriptCategory.englishLike),
    );

    expect(desktop.visualDensity, VisualDensity.compact);
    expect(localized.textTheme.bodyMedium?.fontFamily, 'Segoe UI');
    expect(
      localized.textTheme.bodyMedium?.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
    expect(localized.primaryTextTheme.bodyMedium?.fontFamily, 'Segoe UI');
    for (final role in <String, (double?, double?)>{
      'bodyMedium': (13, localized.textTheme.bodyMedium?.fontSize),
      'titleLarge': (18, localized.textTheme.titleLarge?.fontSize),
      'labelLarge': (13, localized.textTheme.labelLarge?.fontSize),
    }.entries) {
      final (base, scaled) = role.value;
      expect(
        scaled,
        base,
        reason: '${role.key} must carry the desktop role size',
      );
    }

    // Touch platforms keep both the standard density and the untouched ramp.
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final touch = AppTheme.create(
      seedColor: seed,
      brightness: Brightness.light,
    );
    final touchGeometry = Typography.material2021(
      platform: TargetPlatform.android,
      colorScheme: touch.colorScheme,
    ).englishLike;
    final touchLocalized = ThemeData.localize(
      touch,
      touch.typography.geometryThemeFor(ScriptCategory.englishLike),
    );
    expect(touch.visualDensity, VisualDensity.standard);
    expect(
      touchLocalized.textTheme.titleLarge?.fontSize,
      touchGeometry.titleLarge!.fontSize,
    );
    expect(
      touchLocalized.textTheme.bodyMedium?.fontSize,
      touchGeometry.bodyMedium!.fontSize,
    );
  });

  test('shell sidebar density tokens are public and internally consistent', () {
    expect(AppAdaptiveNavigationBar.sidebarExpandedWidth, 224);
    expect(AppAdaptiveNavigationBar.sidebarCompactWidth, 196);
    expect(AppAdaptiveNavigationBar.sidebarIconOnlyWidth, 60);
    expect(AppAdaptiveNavigationBar.sidebarWideBreakpoint, 1200);
    expect(AppAdaptiveNavigationBar.sidebarRadius, 10);
    expect(AppAdaptiveNavigationBar.navigationItemHeight, 28);
    expect(AppAdaptiveNavigationBar.navigationItemRadius, 10);
    expect(AppAdaptiveNavigationBar.navigationIconSize, 18);
    expect(AppAdaptiveNavigationBar.quickActionIconSize, 18);
    expect(AppAdaptiveNavigationBar.sidebarHeaderHeight, 32);
    expect(AppAdaptiveNavigationBar.sidebarHeaderIconSize, 22);
    expect(AppAdaptiveNavigationBar.bottomBarHeight, 72);

    // The desktop shell must stay narrower than a phone-density rail would be,
    // and its rows tighter than a 48dp Material list tile.
    expect(
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
      lessThan(240),
      reason: 'the desktop sidebar is the dense variant',
    );
    expect(
      AppAdaptiveNavigationBar.navigationItemHeight,
      lessThan(48),
      reason: 'navigation rows must not use the touch list-tile height',
    );
    expect(
      AppAdaptiveNavigationBar.sidebarCompactWidth,
      greaterThan(AppAdaptiveNavigationBar.sidebarIconOnlyWidth),
    );
    expect(
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
      greaterThan(AppAdaptiveNavigationBar.sidebarCompactWidth),
    );
    expect(AppAdaptiveNavigationBar.sidebarWideBreakpoint, greaterThan(1100));
  });

  testWidgets('wide, compact and icon-only widths follow the tokens', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const destinations = <AppDestination>[
      AppDestination('One', Icons.looks_one_outlined, Icons.looks_one_rounded),
      AppDestination('Two', Icons.looks_two_outlined, Icons.looks_two_rounded),
    ];
    final sidebar = find.byKey(
      const ValueKey('app-adaptive-navigation-sidebar'),
    );

    Future<void> pumpAt(TargetPlatform platform, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            platform: platform,
          ),
          home: AppAdaptiveNavigationBar(
            selectedIndex: 1,
            onDestinationSelected: _ignoreIndex,
            destinations: destinations,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    // Desktop at or above the wide breakpoint keeps the expanded rail.
    await pumpAt(TargetPlatform.windows, const Size(1440, 900));
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
    );

    // A desktop window below the breakpoint collapses to the icon rail.
    await pumpAt(TargetPlatform.windows, const Size(1100, 900));
    expect(
      tester.getSize(sidebar).width,
      AppAdaptiveNavigationBar.sidebarIconOnlyWidth,
    );

    // A landscape touch shell keeps its own centered destination rail.
    await pumpAt(TargetPlatform.android, const Size(1100, 900));
    expect(sidebar, findsNothing);
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey('app-adaptive-navigation-mobile-rail')),
          )
          .width,
      AppAdaptiveNavigationBar.mobileRailWidth,
    );

    // Portrait touch shells hand navigation to the bottom bar.
    await pumpAt(TargetPlatform.android, const Size(600, 1000));
    expect(sidebar, findsNothing);
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
      findsOneWidget,
    );
  });

  test('demo sidebar widths stay viewport bounded and public', () {
    expect(appSidebarParallaxFactor, greaterThan(0));
    expect(appSidebarViewportFraction, inInclusiveRange(.2, .3));
    expect(appSidebarMinWidth, lessThan(appSidebarMaxWidth));
    expect(
      AppSidebarLayout.resolveSidebarWidth(600),
      appSidebarMinWidth,
      reason: 'a narrow window clamps to the minimum',
    );
    expect(
      AppSidebarLayout.resolveSidebarWidth(6000),
      appSidebarMaxWidth,
      reason: 'an ultra-wide window clamps to the maximum',
    );
    expect(
      AppSidebarLayout.resolveSidebarWidth(1528),
      greaterThan(appSidebarMinWidth),
    );

    const masterDetail = AppSidebarMasterDetailLayout(
      sidebar: SizedBox(),
      detail: SizedBox(),
      compactSidebarOpen: false,
      onCompactSidebarChanged: _ignoreToggle,
    );
    expect(
      masterDetail.sidebarWidth,
      isNull,
      reason: 'the default width resolves from the desktop/mobile profile',
    );
    expect(masterDetail.breakpoint, isNull);
    expect(
      AppSidebarLayout.resolveSidebarWidth(1000, desktop: true),
      AppAdaptiveNavigationBar.sidebarCompactWidth,
    );
    expect(
      AppSidebarLayout.resolveSidebarWidth(1280, desktop: true),
      AppAdaptiveNavigationBar.sidebarExpandedWidth,
    );
  });

  test('the responsive grid resolves columns from available width', () {
    expect(resolveAdaptiveColumnCount(availableWidth: 0), 1);
    expect(resolveAdaptiveColumnCount(availableWidth: 260), 1);
    expect(resolveAdaptiveColumnCount(availableWidth: 560), 2);
    expect(
      resolveAdaptiveColumnCount(availableWidth: 8000),
      8,
      reason: 'maxColumns caps ultra-wide windows',
    );

    expect(
      resolveAdaptiveItemWidth(availableWidth: 560, columns: 2),
      closeTo((560 - 14) / 2, .001),
    );
    expect(resolveAdaptiveItemWidth(availableWidth: 0, columns: 2), 0);

    // The switch width never fires before the greedy crossing, and the
    // single-column boundary stays at the max item width.
    expect(resolveAdaptiveSwitchWidth(columns: 1), 320);
    expect(
      resolveAdaptiveSwitchWidth(columns: 2),
      greaterThanOrEqualTo(320 * 2 + 14),
    );
    expect(
      resolveAdaptiveSwitchWidth(columns: 3),
      greaterThan(resolveAdaptiveSwitchWidth(columns: 2)),
    );

    const grid = AppResponsiveGrid(itemCount: 0, itemBuilder: _noItem);
    expect(grid.minItemWidth, isNull);
    expect(grid.maxItemWidth, isNull);
    expect(grid.maxColumns, isNull);
    expect(grid.hysteresis, 48);
    expect(grid.itemExtent, isNull);
    const configured = AppResponsiveGrid(
      itemCount: 0,
      itemBuilder: _noItem,
      minItemWidth: 260,
      maxItemWidth: 320,
      maxColumns: 8,
      itemExtent: 184,
    );
    expect(configured.minItemWidth, 260);
    expect(configured.maxItemWidth, 320);
    expect(configured.maxColumns, 8);
    expect(configured.itemExtent, 184);
  });
}

Widget? _noItem(BuildContext context, int index) => null;

void _ignoreToggle(bool value) {}

void _ignoreIndex(int value) {}

import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_design/src/pages/rules/rules_page.dart';
import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';

void _expectRoutePageHeaders(
  WidgetTester tester, {
  required String reason,
  required String rootTitle,
}) {
  final headers = find.byType(AppPageHeader).evaluate().toList();
  expect(headers, isNotEmpty, reason: reason);
  final widgets = [
    for (final element in headers) element.widget as AppPageHeader,
  ];
  final roots = widgets
      .where((header) => header.title == rootTitle)
      .toList(growable: false);
  expect(roots, hasLength(1), reason: '$reason has one page root header');

  for (final element in headers) {
    final headerWidget = element.widget as AppPageHeader;
    final header = find.byElementPredicate(
      (candidate) => identical(candidate, element),
    );
    final isRoot = headerWidget.title == rootTitle;
    expect(header, findsOneWidget, reason: '$reason: ${headerWidget.title}');
    expect(
      find.descendant(
        of: header,
        matching: find.byType(AppMasterDetailPaneHeader),
      ),
      findsOneWidget,
      reason: '$reason: ${headerWidget.title}',
    );
    expect(
      find.descendant(of: header, matching: find.byType(ColoredBox)),
      findsNothing,
      reason:
          '$reason desktop header inherits its page surface: ${headerWidget.title}',
    );
    final title = find.descendant(
      of: header,
      matching: find.text(headerWidget.title),
    );
    expect(title, findsOneWidget, reason: '$reason: ${headerWidget.title}');
    expect(
      tester.getTopLeft(title).dy,
      greaterThanOrEqualTo(AppUiTokens.windowsTitleBarHeight),
      reason: '$reason: ${headerWidget.title}',
    );
    if (isRoot) {
      expect(
        tester.getRect(header).top,
        0,
        reason: '$reason: root header starts at the page surface top',
      );
    } else {
      expect(
        tester.getRect(header).top,
        greaterThanOrEqualTo(0),
        reason: '$reason: nested header stays inside the page surface',
      );
    }
  }
}

void main() {
  for (final acrylic in [false, true]) {
    testWidgets(
      'component route headers use the standard page background acrylic=$acrylic',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final navigator = GlobalKey<NavigatorState>();
        final theme = AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
          transparentWindow: acrylic,
        );
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            theme: theme,
            builder: (_, child) => WindowChrome(
              title: 'Component header regression',
              nativeMaterialVisible: acrylic,
              child: child!,
            ),
            home: const SizedBox.expand(),
          ),
        );
        for (final kind in [
          ControlDemoKind.slider,
          ControlDemoKind.textField,
          ControlDemoKind.adaptiveActionMenu,
          ControlDemoKind.customPaintedSignalControl,
          ControlDemoKind.floatingActionButton,
          ControlDemoKind.navigationBar,
          ControlDemoKind.pinnedMultiSelectLayout,
          ControlDemoKind.independentPageTransition,
          ControlDemoKind.dynamicIslandMessage,
        ]) {
          final definition = controlCatalog.singleWhere(
            (item) => item.kind == kind && item.enabled,
          );
          navigator.currentState!.push<void>(
            MaterialPageRoute(
              builder: (_) => ControlTestPage(definition: definition),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('component-page-standard-header')),
            findsOneWidget,
            reason: definition.id,
          );
          expect(find.byType(AppBar), findsNothing, reason: definition.id);
          _expectRoutePageHeaders(
            tester,
            reason: definition.id,
            rootTitle: definition.title,
          );
          if (kind == ControlDemoKind.floatingActionButton) {
            expect(find.byType(FloatingActionButton), findsOneWidget);
          }
          if (kind == ControlDemoKind.navigationBar) {
            expect(find.byType(NavigationBar), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: definition.id);
          navigator.currentState!.pop();
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }

  for (final acrylic in [false, true]) {
    testWidgets(
      'rules page root and nested headers share the page background acrylic=$acrylic',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller = AppRulesController(
          bundle: rootBundle,
          storage: _MemoryRulesStorage(),
          exporter: const _NoopRulesExporter(),
        );
        addTearDown(controller.dispose);
        await tester.runAsync(controller.load);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
              transparentWindow: acrylic,
            ),
            builder: (_, child) => WindowChrome(
              title: 'Rules header regression',
              nativeMaterialVisible: acrylic,
              child: child!,
            ),
            home: Scaffold(body: RulesPage(controller: controller)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('rules-master-pane')), findsOneWidget);
        expect(find.byKey(const ValueKey('rules-detail-pane')), findsOneWidget);
        expect(find.byType(AppBar), findsNothing);
        _expectRoutePageHeaders(
          tester,
          reason: 'rules-page-acrylic-$acrylic',
          rootTitle: '规则',
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }

  testWidgets('wide settings pane backgrounds extend through the caption', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final capture = GlobalKey();
    final theme = AppTheme.create(
      seedColor: Colors.blue,
      brightness: Brightness.dark,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (_, child) => RepaintBoundary(
          key: capture,
          child: WindowChrome(title: 'Settings', child: child!),
        ),
        home: SettingsPage(
          themeMode: ThemeMode.dark,
          onThemeModeChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final master = find.byKey(const ValueKey('settings-wide-master'));
    final detail = find.byKey(const ValueKey('settings-wide-detail'));
    expect(tester.getRect(master).top, 0);
    expect(tester.getRect(detail).top, 0);
    expect(
      tester.widget<Material>(detail).borderRadius,
      const BorderRadius.only(
        topLeft: Radius.circular(AppUiTokens.desktopSurfaceRadius),
        bottomLeft: Radius.circular(AppUiTokens.desktopSurfaceRadius),
      ),
    );
    for (final title in ['设置', '外观']) {
      expect(
        tester.getTopLeft(find.text(title).first).dy,
        greaterThanOrEqualTo(AppUiTokens.windowsTitleBarHeight),
      );
    }
    final boundary =
        capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await tester.runAsync(() => boundary.toImage());
    final data = await tester.runAsync(
      () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    final bytes = data!.buffer.asUint8List();
    Color pixel(int x, int y) {
      final offset = (y * image!.width + x) * 4;
      return Color.fromARGB(
        bytes[offset + 3],
        bytes[offset],
        bytes[offset + 1],
        bytes[offset + 2],
      );
    }

    expect(pixel(8, 12), tester.widget<Material>(master).color);
    final detailLeft = tester.getRect(detail).left.round();
    expect(pixel(detailLeft + 1, 1), theme.colorScheme.surface);
    expect(pixel(detailLeft + 32, 12), tester.widget<Material>(detail).color);
    expect(pixel(detailLeft + 8, 12), tester.widget<Material>(detail).color);
    image!.dispose();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  for (final acrylic in [false, true]) {
    testWidgets(
      'navigation extends under the caption with Material navigation hierarchy acrylic=$acrylic',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
              transparentWindow: acrylic,
            ),
            home: WindowChrome(
              title: 'Shared window background',
              nativeMaterialVisible: acrylic,
              child: AppAdaptiveNavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                appTitle: 'Navigation title',
                destinations: const [
                  AppDestination('Home', Icons.home_outlined, Icons.home),
                ],
                child: const AppPageHeader(title: 'Page title'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final navigation = find.byKey(
          const ValueKey('app-navigation-acrylic-tint'),
        );
        expect(tester.getRect(navigation).top, 0);
        expect(tester.getRect(navigation).height, 900);
        final theme = Theme.of(tester.element(navigation));
        expect(
          tester.widget<ColoredBox>(navigation).color,
          theme.extension<AppSurfaceHierarchy>()!.navigationSurface,
        );
        expect(
          tester.getTopLeft(find.text('Navigation title')).dy,
          greaterThanOrEqualTo(AppUiTokens.windowsTitleBarHeight),
        );
        expect(
          tester.getTopLeft(find.text('Page title')).dy,
          greaterThanOrEqualTo(AppUiTokens.windowsTitleBarHeight),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }

  test('blank template forwards native material to its single shared root', () {
    final app = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/lib/src/app.dart',
    ).readAsStringSync();
    expect(
      app,
      contains('nativeMaterialVisible: _windowsBackdrop.nativeActive'),
    );
    expect(app, isNot(contains('WindowsBackdropMaterial(')));
    expect(app, isNot(contains('wallpaperPath()')));
  });

  testWidgets('real showcase component pages stay below the shared caption', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        builder: (_, child) => WindowChrome(title: 'Showcase', child: child!),
        home: const SizedBox.expand(),
      ),
    );
    for (final kind in [
      ControlDemoKind.adaptiveMasterDetail,
      ControlDemoKind.sidebarMasterDetail,
      ControlDemoKind.sidebarLayout,
      ControlDemoKind.navigationBar,
      ControlDemoKind.navigationRail,
    ]) {
      final definition = controlCatalog.singleWhere(
        (item) => item.kind == kind,
      );
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => ControlTestPage(definition: definition),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(ControlTestPage)).dy,
        0,
        reason: definition.id,
      );
      expect(
        tester
            .getRect(find.byKey(const ValueKey('windows-custom-titlebar')))
            .top,
        0,
        reason: definition.id,
      );
      expect(
        MediaQuery.paddingOf(tester.element(find.byType(ControlTestPage))).top,
        AppUiTokens.windowsTitleBarHeight,
        reason: definition.id,
      );
      expect(tester.takeException(), isNull, reason: definition.id);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  for (final acrylic in [false, true]) {
    testWidgets(
      'caption inherits page background with acrylic=$acrylic across routes',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final navigator = GlobalKey<NavigatorState>();
        final capture = GlobalKey();
        final theme = AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
          transparentWindow: acrylic,
        );

        Widget page(String id, Color fill) => Scaffold(
          key: ValueKey(id),
          backgroundColor: fill,
          appBar: AppBar(title: Text(id), backgroundColor: fill),
          body: const SizedBox.expand(),
        );

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            theme: theme,
            builder: (_, child) => RepaintBoundary(
              key: capture,
              child: WindowChrome(
                title: 'Caption background regression',
                nativeMaterialVisible: acrylic,
                child: child!,
              ),
            ),
            home: page('first-component', Colors.orange),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> verify(String id, Color fill) async {
          final caption = tester.getRect(
            find.byKey(const ValueKey('windows-custom-titlebar')),
          );
          final pageRect = tester.getRect(find.byKey(ValueKey(id)));
          expect(caption.top, 0);
          expect(pageRect.top, 0);
          expect(
            MediaQuery.paddingOf(tester.element(find.byKey(ValueKey(id)))).top,
            AppUiTokens.windowsTitleBarHeight,
            reason:
                'Content consumes the caption safe area without moving its background.',
          );
          final boundary =
              capture.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await tester.runAsync(() => boundary.toImage());
          final data = await tester.runAsync(
            () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
          );
          final bytes = data!.buffer.asUint8List();
          Color pixel(int x, int y) {
            final offset = (y * image!.width + x) * 4;
            return Color.fromARGB(
              bytes[offset + 3],
              bytes[offset],
              bytes[offset + 1],
              bytes[offset + 2],
            );
          }

          final expected = fill;
          expect(pixel(8, 12).toARGB32(), expected.toARGB32());
          expect(pixel(300, 12).toARGB32(), expected.toARGB32());
          image!.dispose();
        }

        await verify('first-component', Colors.orange);
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => page('second-component', Colors.green),
          ),
        );
        await tester.pumpAndSettle();
        await verify('second-component', Colors.green);
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        await verify('first-component', Colors.orange);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      },
    );
  }
}

class _MemoryRulesStorage implements AppRulesOverrideStorage {
  Map<String, AppRuleOverride> values = <String, AppRuleOverride>{};

  @override
  Future<Map<String, AppRuleOverride>> load() async =>
      Map<String, AppRuleOverride>.from(values);

  @override
  Future<void> save(Map<String, AppRuleOverride> overrides) async {
    values = Map<String, AppRuleOverride>.from(overrides);
  }
}

class _NoopRulesExporter implements AppRulesExporter {
  const _NoopRulesExporter();

  @override
  Future<AppRulesExportResult> exportJson({
    required String fileName,
    required String contents,
  }) async {
    return const AppRulesExportResult(
      destination: '',
      isBrowserDownload: false,
    );
  }
}

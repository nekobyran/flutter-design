import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('blank template forwards native material to its single shared root', () {
    final app = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/lib/src/app.dart',
    ).readAsStringSync();
    expect(app, contains('nativeMaterialVisible: _windowsBackdropEnabled'));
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
        AppUiTokens.windowsTitleBarHeight,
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
        0,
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
    testWidgets('caption belongs to root with acrylic=$acrylic across routes', (
      tester,
    ) async {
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

      Future<void> verify(String id) async {
        final caption = tester.getRect(
          find.byKey(const ValueKey('windows-custom-titlebar')),
        );
        final pageRect = tester.getRect(find.byKey(ValueKey(id)));
        expect(caption.top, 0);
        expect(pageRect.top, caption.bottom);
        expect(
          MediaQuery.paddingOf(tester.element(find.byKey(ValueKey(id)))).top,
          0,
          reason: 'The shell consumes the caption inset once.',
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

        final expected = acrylic
            ? Colors.transparent
            : theme.colorScheme.surface;
        expect(pixel(8, 12), expected);
        expect(pixel(300, 12), expected);
        image!.dispose();
      }

      await verify('first-component');
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => page('second-component', Colors.green),
        ),
      );
      await tester.pumpAndSettle();
      await verify('second-component');
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await verify('first-component');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

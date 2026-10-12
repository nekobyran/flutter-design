import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/windows_backdrop_material.dart';

/// Builds a solid PNG on disk so the widget decodes a real file the same way it
/// decodes the desktop wallpaper at runtime.
Future<File> _writeSolidWallpaper(Color color) async {
  final recorder = ui.PictureRecorder();
  Canvas(
    recorder,
  ).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = color);
  final image = await recorder.endRecording().toImage(8, 8);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(
    '${Directory.systemTemp.createTempSync('flutter-design-backdrop').path}'
    '${Platform.pathSeparator}wallpaper.png',
  );
  file.writeAsBytesSync(data!.buffer.asUint8List());
  return file;
}

Future<Color> _renderedPixel(GlobalKey key, WidgetTester tester) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  final data = await image.toByteData();
  final bytes = data!.buffer.asUint8List();
  final pixels = image.width * image.height;
  final offset = ((pixels ~/ 2) - 1) * 4;
  return Color.fromARGB(
    bytes[offset + 3],
    bytes[offset],
    bytes[offset + 1],
    bytes[offset + 2],
  );
}

/// Image encoding and decoding run on the real event loop, which the widget
/// tester does not pump by default. Each settle hands the loop a real slice of
/// time and then applies any rebuild the decode scheduled.
Future<void> _settleMaterial(WidgetTester tester) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('the backdrop material paints the decoded wallpaper image', (
    tester,
  ) async {
    final wallpaper = (await tester.runAsync(
      () => _writeSolidWallpaper(const Color(0xFF3FA9F5)),
    ))!;
    addTearDown(() {
      if (wallpaper.parent.existsSync()) {
        wallpaper.parent.deleteSync(recursive: true);
      }
    });
    final key = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: WindowsBackdropMaterial(
            wallpaperPath: wallpaper.path,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await _settleMaterial(tester);

    // The layer is opaque: the desktop-derived material is what the app's
    // translucent navigation and background layers composite over.
    final pixel = (await tester.runAsync(() => _renderedPixel(key, tester)))!;
    expect(pixel.a, closeTo(1, .02));
    expect((pixel.r - const Color(0xFF3FA9F5).r).abs(), lessThan(0.02));
    expect((pixel.g - const Color(0xFF3FA9F5).g).abs(), lessThan(0.02));
    expect((pixel.b - const Color(0xFF3FA9F5).b).abs(), lessThan(0.02));
  });

  testWidgets('a missing wallpaper leaves the child layer untouched', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: WindowsBackdropMaterial(
            wallpaperPath: r'Z:\definitely-missing\wallpaper.png',
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await _settleMaterial(tester);
    final pixel = (await tester.runAsync(() => _renderedPixel(key, tester)))!;
    expect(pixel.a, 0);
  });

  test(
    'runtime, template and asset mirrors ship the same material contract',
    () {
      final runtime = File('lib/src/app.dart').readAsStringSync();
      final runtimeHost = File(
        'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
      ).readAsStringSync();
      final runtimeAdapter = File(
        'lib/src/shared/platform/app_windows_backdrop_platform.dart',
      ).readAsStringSync();
      const templateRoot =
          'skill-package/flutter-app-design/templates/initialized_blank_flutter';
      final templateApp = File(
        '$templateRoot/lib/src/app.dart',
      ).readAsStringSync();
      // The native material lives in the plugin, not in the runner, so the two
      // mirrors carry the same plugin host the package ships.
      final templateHost = File(
        '$templateRoot/plugin/flutter_design_windows/windows/'
        'window_chrome_host.cpp',
      ).readAsStringSync();
      final assetHost = File(
        'skill-package/flutter-app-design/assets/plugin/flutter_design_windows/'
        'windows/window_chrome_host.cpp',
      ).readAsStringSync();
      final assetWidget = File(
        'skill-package/flutter-app-design/assets/shared/widgets/'
        'windows_backdrop_material.dart',
      );
      final runtimeChrome = File(
        'lib/src/shared/window_chrome.dart',
      ).readAsStringSync();
      final runtimeNavigation = File(
        'lib/src/shared/widgets/adaptive_navigation_bar.dart',
      ).readAsStringSync();
      const acrylicScopeAssetPath =
          'skill-package/flutter-app-design/assets/shared/widgets/'
          'app_acrylic_material.dart';

      // Both mirrors arm the material through the same channel and gate their
      // translucent root surfaces on the platform's answer. Private field names
      // may differ: the runtime app carries the material preference and the
      // blank template does not.
      for (final source in [runtime, templateApp]) {
        expect(source, contains('AppWindowsBackdropController('));
        expect(
          source,
          contains('materialAnimation: _windowsBackdrop.progress'),
        );
        expect(source, contains('transparentWindow: _'));
      }

      // The runtime re-arms the material with the brightness the app is
      // actually showing: the native tint is baked into the accent brush, so it
      // does not follow a Flutter-side theme change on its own.
      expect(runtime, contains('dark: _effectiveDark'));
      expect(runtime, contains('setDark(_effectiveDark)'));

      // Transparency is gated on the published scope, so no layer can stand
      // down while the platform material is not armed. The scope is provided by
      // the window chrome and consumed by the navigation shell.
      expect(
        runtime,
        contains('nativeMaterialVisible: _windowsBackdrop.nativeActive'),
      );
      for (final source in [runtimeChrome, runtimeNavigation]) {
        expect(source, contains('AppAcrylicMaterial'));
      }
      expect(
        File(acrylicScopeAssetPath).readAsStringSync(),
        contains('class AppAcrylicMaterial'),
      );

      // The plugin owns the runtime material and publishes its active state
      // back to Flutter. The template and asset mirrors ship that plugin host
      // verbatim, so the material contract cannot drift between the three.
      for (final host in [runtimeHost, templateHost, assetHost]) {
        expect(host, contains('SetBackdropEnabled'));
        expect(host, contains('"activeChanged"'));
      }
      expect(templateHost, runtimeHost);
      expect(assetHost, runtimeHost);
      expect(runtimeAdapter, contains("invokeMethod<bool>('setEnabled'"));
      expect(runtimeAdapter, contains("MethodChannel('app/windows_backdrop')"));

      // The wallpaper widget stays published as a reusable asset for shells
      // that want a Flutter-painted material instead of the DWM one.
      expect(assetWidget.existsSync(), isTrue);
      expect(
        assetWidget.readAsStringSync(),
        contains('class WindowsBackdropMaterial'),
      );
    },
  );
}

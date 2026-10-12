import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Real Windows proof for the desktop material.
///
/// Every channel call is answered by the actual runner (`MethodChannelAppWindowsBackdropPlatform`
/// -> `app/windows_backdrop` in
/// `plugin/flutter_design_windows/windows/window_chrome_host.cpp`). Nothing
/// here fabricates a native reply: [_RealBackdropRecorder] only forwards to the
/// real platform and records the request sequence so the test can show the
/// material is armed once and reused across route navigation.
///
/// The screenshots are `RepaintBoundary` captures of the Flutter layer. They
/// prove the Flutter-side cover gradient; they are not desktop screenshots and
/// do not by themselves prove the DWM material is visible on screen.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final evidenceDir =
      Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR'] ?? 'build';
  final detail = StringBuffer();
  binding.allTestsPassed.future.then((passed) async {
    final file = File('$evidenceDir/native-material-result.txt');
    await file.parent.create(recursive: true);
    await file.writeAsString(passed ? 'PASS' : 'FAIL');
    final detailFile = File('$evidenceDir/native-material-detail.txt');
    await detailFile.writeAsString(detail.toString());
  });

  Future<void> writeDetail() async {
    final file = File('$evidenceDir/native-material-detail.txt');
    await file.parent.create(recursive: true);
    await file.writeAsString(detail.toString());
  }

  /// Advances real frames and the real event loop together, so the platform
  /// channel reply and the reveal animation can both make progress.
  Future<void> settleFrames(WidgetTester tester, {int frames = 8}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
    }
  }

  Future<void> pumpUntil(
    WidgetTester tester,
    bool Function() done, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (!done() && DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
    }
  }

  double coverAlpha(WidgetTester tester, Key key) => tester
      .widget<ColoredBox>(
        find
            .descendant(of: find.byKey(key), matching: find.byType(ColoredBox))
            .first,
      )
      .color
      .a;

  Future<void> capture(
    WidgetTester tester,
    GlobalKey boundary,
    String name,
  ) async {
    // A native `activeChanged` notification can arrive after the last settle
    // and mark this subtree dirty. `RenderRepaintBoundary.toImage` asserts on a
    // pending paint, so flush one clean frame before reading the layer.
    await tester.pump();
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$evidenceDir/native-material-$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  }

  testWidgets(
    'real Windows controller fades the desktop material cover in and out',
    (tester) async {
      final recorder = _RealBackdropRecorder(
        MethodChannelAppWindowsBackdropPlatform(),
      );
      final controller = AppWindowsBackdropController(
        vsync: tester,
        platform: recorder,
        enabled: false,
        platformAvailable: true,
      );
      addTearDown(controller.dispose);
      final boundary = GlobalKey();
      const coverKey = ValueKey('native-material-cover');
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: boundary,
            child: ListenableBuilder(
              listenable: controller,
              builder: (_, _) => AppAcrylicMaterial(
                visible: controller.nativeActive,
                progress: controller.progress,
                child: AppAcrylicSurface(
                  key: coverKey,
                  opaqueColor: const Color(0xFF2050A0),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      await settleFrames(tester);
      await controller.initialize();
      await settleFrames(tester);

      detail.writeln('test=controller-gradient');
      detail.writeln('supported=${controller.supported}');
      if (!controller.supported) {
        detail.writeln('result=unsupported-host');
        await writeDetail();
        markTestSkipped(
          'The runner reports IsBackdropEnvironmentAvailable()=false, so the '
          'native material cannot be armed on this host; no native proof.',
        );
        return;
      }

      expect(coverAlpha(tester, coverKey), 1);
      expect(controller.nativeActive, isFalse);

      // Enable: the native brush is armed first, then the opaque Flutter cover
      // fades out. Sampling every pumped frame records the gradient.
      final enableProgress = <double>[];
      final enabling = controller.setEnabled(true);
      await pumpUntil(tester, () {
        enableProgress.add(controller.progress.value);
        return controller.progress.value >= 1 && controller.nativeActive;
      });
      await enabling;
      await settleFrames(tester);
      await capture(tester, boundary, 'enabled');
      detail.writeln('enableNativeRequests=${recorder.enables}');
      detail.writeln('enableSamples=${enableProgress.length}');
      detail.writeln('enableMin=${_min(enableProgress).toStringAsFixed(3)}');
      detail.writeln('enableMax=${_max(enableProgress).toStringAsFixed(3)}');
      expect(controller.nativeActive, isTrue);
      expect(controller.progress.value, 1);
      expect(coverAlpha(tester, coverKey), 0);
      expect(
        enableProgress.any((value) => value > .02 && value < .98),
        isTrue,
        reason: 'Reveal must be a continuous gradient, not a hard switch.',
      );

      // Disable: the cover fades back to opaque, then the brush is released.
      final disableProgress = <double>[];
      final disabling = controller.setEnabled(false);
      await pumpUntil(tester, () {
        disableProgress.add(controller.progress.value);
        return controller.progress.value <= 0 && !controller.nativeActive;
      });
      await disabling;
      await settleFrames(tester);
      await capture(tester, boundary, 'disabled');
      detail.writeln('disableNativeRequests=${recorder.enables}');
      detail.writeln('disableSamples=${disableProgress.length}');
      detail.writeln(
        'disableMid=${disableProgress.where((v) => v > .02 && v < .98).length}',
      );
      expect(controller.nativeActive, isFalse);
      expect(controller.progress.value, 0);
      expect(coverAlpha(tester, coverKey), 1);
      expect(
        disableProgress.any((value) => value > .02 && value < .98),
        isTrue,
        reason: 'Hide must be a continuous gradient, not a hard switch.',
      );
      expect(recorder.enables, <bool>[
        true,
        false,
      ], reason: 'One arm and one release own the whole cycle.');
      expect(tester.takeException(), isNull);
      detail.writeln('result=pass');
      await writeDetail();
    },
  );

  testWidgets('settings detail route reuses the armed desktop material', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final recorder = _RealBackdropRecorder(
      MethodChannelAppWindowsBackdropPlatform(),
    );
    final controller = AppWindowsBackdropController(
      vsync: tester,
      platform: recorder,
      enabled: true,
      platformAvailable: true,
    );
    addTearDown(controller.dispose);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
          transparentWindow: true,
        ),
        // The capture boundary and the acrylic scope wrap the Navigator, not
        // the home route. A boundary inside `home` stops being painted once
        // the settings page pushes an opaque route (so `toImage` asserts on a
        // pending paint), and the pushed route would not share the scope.
        builder: (context, child) => ListenableBuilder(
          listenable: controller,
          builder: (_, _) => AppAcrylicMaterial(
            visible: controller.nativeActive,
            progress: controller.progress,
            child: RepaintBoundary(key: boundary, child: child!),
          ),
        ),
        home: Scaffold(
          backgroundColor: Colors.transparent,
          body: SettingsPage(
            themeMode: ThemeMode.system,
            acrylicMaterialEnabled: true,
            acrylicMaterialAvailable: true,
            onThemeModeChanged: (_) {},
            onAcrylicMaterialChanged: (_) {},
          ),
        ),
      ),
    );
    await settleFrames(tester);
    await controller.initialize();
    await pumpUntil(
      tester,
      () => controller.progress.value >= 1 && controller.nativeActive,
    );
    await settleFrames(tester);

    detail.writeln('test=settings-route-reuse');
    detail.writeln('supported=${controller.supported}');
    if (!controller.supported) {
      detail.write('result=unsupported-host\n');
      await writeDetail();
      markTestSkipped(
        'The runner reports IsBackdropEnvironmentAvailable()=false, so the '
        'native material cannot be armed on this host; no native proof.',
      );
      return;
    }
    expect(controller.nativeActive, isTrue);
    final armed = List<bool>.of(recorder.enables);
    detail.writeln('armedRequests=$armed');

    // Compact master opens an independent detail route.
    await tester.tap(find.byKey(const ValueKey('settings-master-item-1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-compact-detail-route')),
      findsOneWidget,
    );
    await capture(tester, boundary, 'settings-compact-detail');

    // Crossing the breakpoint collapses that route into the wide detail pane.
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-compact-detail-route')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('settings-detail-header-1')),
      findsOneWidget,
    );

    // Returning to compact reopens the same route.
    tester.view.physicalSize = const Size(700, 1000);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-compact-detail-route')),
      findsOneWidget,
    );
    await capture(tester, boundary, 'settings-route-returned');

    // The window material must survive the whole route round trip untouched.
    expect(controller.nativeActive, isTrue);
    expect(controller.progress.value, 1);
    expect(
      recorder.enables,
      armed,
      reason: 'Route navigation must reuse the already armed material.',
    );
    expect(tester.takeException(), isNull);
    detail.writeln('result=pass');
    await writeDetail();
  });
}

double _min(List<double> values) => values.reduce((a, b) => a < b ? a : b);

double _max(List<double> values) => values.reduce((a, b) => a > b ? a : b);

/// Forwards every call to the real platform and records the arm/release
/// requests. It never invents a native answer.
class _RealBackdropRecorder implements AppWindowsBackdropPlatform {
  _RealBackdropRecorder(this._inner);

  final AppWindowsBackdropPlatform _inner;
  final List<bool> enables = <bool>[];

  @override
  Stream<bool> get activeChanges => _inner.activeChanges;

  @override
  Future<bool> isSupported() => _inner.isSupported();

  @override
  Future<bool> setEnabled(bool enabled, {bool dark = false}) {
    enables.add(enabled);
    return _inner.setEnabled(enabled, dark: dark);
  }

  @override
  Future<String?> wallpaperPath() => _inner.wallpaperPath();
}

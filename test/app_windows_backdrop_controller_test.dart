import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

class _NativeMaterial implements AppWindowsBackdropPlatform {
  final changes = StreamController<bool>.broadcast();
  final calls = <({bool enabled, bool dark, double progress})>[];
  double Function() readProgress = () => 0;
  Completer<bool>? enableGate;
  Completer<bool>? disableGate;
  bool rejectEnable = false;

  @override
  Stream<bool> get activeChanges => changes.stream;

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<String?> wallpaperPath() async => null;

  @override
  Future<bool> setEnabled(bool enabled, {bool dark = false}) async {
    calls.add((enabled: enabled, dark: dark, progress: readProgress()));
    if (enabled && rejectEnable) {
      throw PlatformException(code: 'compositor_unavailable');
    }
    if (enabled && enableGate != null) return enableGate!.future;
    if (!enabled && disableGate != null) return disableGate!.future;
    return true;
  }
}

Future<AppWindowsBackdropController> _mount(
  WidgetTester tester,
  _NativeMaterial native,
) async {
  final controller = AppWindowsBackdropController(
    vsync: tester,
    platform: native,
    platformAvailable: true,
    enabled: false,
  );
  native.readProgress = () => controller.progress.value;
  addTearDown(controller.dispose);
  addTearDown(native.changes.close);
  await controller.initialize();
  await tester.pumpWidget(
    MaterialApp(
      home: ListenableBuilder(
        listenable: controller,
        builder: (_, _) => AppAcrylicMaterial(
          visible: controller.nativeActive,
          progress: controller.progress,
          child: const AppAcrylicSurface(
            key: ValueKey('material-surface'),
            opaqueColor: Colors.blue,
            child: Center(
              child: Material(color: Colors.white, child: Text('Content')),
            ),
          ),
        ),
      ),
    ),
  );
  return controller;
}

Color _fill(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find
          .descendant(
            of: find.byKey(const ValueKey('material-surface')),
            matching: find.byType(ColoredBox),
          )
          .first,
    )
    .color;

void main() {
  testWidgets(
    'native material stays armed until background fade-out completes',
    (tester) async {
      final native = _NativeMaterial();
      final controller = await _mount(tester, native);
      final enable = controller.setEnabled(true);
      await tester.pump();
      expect(controller.nativeActive, isTrue);
      expect(_fill(tester).a, 1);
      await tester.pump(const Duration(milliseconds: 80));
      expect(_fill(tester).a, inExclusiveRange(0, 1));
      expect(
        _fill(tester).b,
        Colors.blue.b,
        reason: 'Fade coverage without darkening the hue.',
      );
      expect(
        tester
            .widget<Material>(
              find
                  .ancestor(
                    of: find.text('Content'),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color,
        Colors.white,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await enable;
      expect(_fill(tester).a, 0);
      final disable = controller.setEnabled(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(_fill(tester).a, inExclusiveRange(0, 1));
      expect(controller.nativeActive, isTrue);
      expect(native.calls.map((call) => call.enabled), [true]);
      await tester.pump(const Duration(milliseconds: 200));
      await disable;
      await tester.pump();
      expect(controller.nativeActive, isFalse);
      expect(_fill(tester).a, 1);
      expect(native.calls.map((call) => call.enabled), [true, false]);
      expect(native.calls.last.progress, 0);
    },
  );

  testWidgets('quick reversal preserves progress and the same native brush', (
    tester,
  ) async {
    final native = _NativeMaterial();
    final controller = await _mount(tester, native);
    unawaited(controller.setEnabled(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    final closing = controller.setEnabled(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final before = controller.progress.value;
    final reopening = controller.setEnabled(true);
    expect(controller.progress.value, before);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    await closing;
    await reopening;
    expect(_fill(tester).a, 0);
    expect(native.calls.map((call) => call.enabled), [true]);
  });

  testWidgets(
    'turning off during native enable never reveals an unready brush',
    (tester) async {
      final native = _NativeMaterial()..enableGate = Completer<bool>();
      final controller = await _mount(tester, native);
      final enabling = controller.setEnabled(true);
      await tester.pump();
      expect(_fill(tester).a, 1);
      final disabling = controller.setEnabled(false);
      native.enableGate!.complete(true);
      await tester.pump();
      await tester.pump();
      await enabling;
      await disabling;
      expect(_fill(tester).a, 1);
      expect(controller.nativeActive, isFalse);
      expect(native.calls.map((call) => call.enabled), [true, false]);
      expect(native.calls.every((call) => call.progress == 0), isTrue);
    },
  );

  testWidgets('native rejection keeps every background opaque', (tester) async {
    final native = _NativeMaterial()..rejectEnable = true;
    final controller = await _mount(tester, native);
    final request = controller.setEnabled(true);
    await tester.pump();
    await request;
    expect(controller.nativeActive, isFalse);
    expect(_fill(tester).a, 1);
    expect(native.calls, hasLength(1));
  });

  testWidgets(
    'reopening while native release is pending keeps the cover opaque',
    (tester) async {
      final native = _NativeMaterial();
      final controller = await _mount(tester, native);
      unawaited(controller.setEnabled(true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      native.disableGate = Completer<bool>();
      final closing = controller.setEnabled(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(native.calls.map((call) => call.enabled), [true, false]);
      final reopening = controller.setEnabled(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(_fill(tester).a, 1);
      native.disableGate!.complete(true);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      await closing;
      await reopening;
      expect(_fill(tester).a, 0);
      expect(native.calls.map((call) => call.enabled), [true, false, true]);
    },
  );

  testWidgets('composition notifications restore opacity and reuse the brush', (
    tester,
  ) async {
    final native = _NativeMaterial();
    final controller = await _mount(tester, native);
    unawaited(controller.setEnabled(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    native.changes.add(false);
    await tester.pump();
    expect(controller.nativeActive, isFalse);
    await tester.pump();
    expect(_fill(tester).a, 1);
    native.changes.add(true);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    expect(_fill(tester).a, 0);
    expect(native.calls.map((call) => call.enabled), [true]);
  });

  testWidgets('reduced motion settles directly before native release', (
    tester,
  ) async {
    final native = _NativeMaterial();
    final controller = await _mount(tester, native);
    controller.setReducedMotion(true);
    final enabling = controller.setEnabled(true);
    await tester.pump();
    await enabling;
    await tester.pump();
    expect(_fill(tester).a, 0);
    final disabling = controller.setEnabled(false);
    await tester.pump();
    await disabling;
    await tester.pump();
    expect(_fill(tester).a, 1);
    expect(native.calls.last.progress, 0);
  });
}

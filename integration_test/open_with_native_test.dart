import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Real Windows / Android proof for the OpenWith icon bridge.
///
/// `MethodChannelAppOpenWithPlatform` reaches the actual runner channel
/// (`app.standard/open_with`):
/// `plugin/flutter_design_windows/windows/open_with_bridge.cpp` on Windows
/// and `MainActivity.kt` on Android. Nothing here fabricates a native reply.
/// The test enumerates handlers for this task's own temporary fixture, decodes
/// the returned RGBA through the same path the dialog uses, and requires at
/// least one icon that decodes and carries visible alpha. It never invokes a
/// handler, so no candidate application is launched.
///
/// Windows keeps the `.txt` fixture and writes evidence to
/// `FLUTTER_DESIGN_EVIDENCE_DIR`. Android uses a task-owned 1x1 PNG fixture so a
/// real image handler resolves, writes the same evidence files under
/// `Directory.systemTemp`, and mirrors the counts to the console log.
///
/// Evidence is summary counts only: handler names, ids and paths stay out of
/// the log, and only this task's own fixture is removed.
const List<int> _probePngBytes = <int>[
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1f,
  0x15,
  0xc4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x01,
  0x73,
  0x52,
  0x47,
  0x42,
  0x00,
  0xae,
  0xce,
  0x1c,
  0xe9,
  0x00,
  0x00,
  0x00,
  0x04,
  0x67,
  0x41,
  0x4d,
  0x41,
  0x00,
  0x00,
  0xb1,
  0x8f,
  0x0b,
  0xfc,
  0x61,
  0x05,
  0x00,
  0x00,
  0x00,
  0x09,
  0x70,
  0x48,
  0x59,
  0x73,
  0x00,
  0x00,
  0x0e,
  0xc3,
  0x00,
  0x00,
  0x0e,
  0xc3,
  0x01,
  0xc7,
  0x6f,
  0xa8,
  0x64,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x44,
  0x41,
  0x54,
  0x18,
  0x57,
  0x63,
  0x50,
  0x58,
  0x90,
  0xf0,
  0x1f,
  0x00,
  0x04,
  0x24,
  0x02,
  0x20,
  0x5d,
  0xb8,
  0x18,
  0x96,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4e,
  0x44,
  0xae,
  0x42,
  0x60,
  0x82,
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final android = !kIsWeb && Platform.isAndroid;
  final evidenceDir = android
      ? Directory.systemTemp.path
      : Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR'] ?? 'build';
  final detail = StringBuffer();

  Future<void> writeResult(bool passed) async {
    final file = File('$evidenceDir/native-open-with-result.txt');
    await file.parent.create(recursive: true);
    await file.writeAsString(passed ? 'PASS' : 'FAIL');
    await File(
      '$evidenceDir/native-open-with-detail.txt',
    ).writeAsString(detail.toString());
    if (android) debugPrint('NATIVE_OPEN_WITH_ANDROID_EVIDENCE\n$detail');
  }

  binding.allTestsPassed.future.then(writeResult);

  testWidgets('native open-with query returns decodable icons with alpha', (
    tester,
  ) async {
    final fixture = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'flutter_design_open_with_probe.${android ? 'png' : 'txt'}',
    );
    if (android) {
      await fixture.writeAsBytes(_probePngBytes);
    } else {
      await fixture.writeAsString('FlutterDesign open-with probe');
    }
    addTearDown(() async {
      if (await fixture.exists()) await fixture.delete();
    });

    const platform = MethodChannelAppOpenWithPlatform();
    final handlers = await platform.queryHandlers(fixture.path);

    var decodedIcons = 0;
    var iconsWithAlpha = 0;
    var visibleAlphaPixels = 0;
    for (final handler in handlers) {
      final icon = handler.icon;
      if (icon == null) continue;
      expect(icon.rgba.length, icon.width * icon.height * 4);
      var opaque = 0;
      for (var index = 3; index < icon.rgba.length; index += 4) {
        if (icon.rgba[index] != 0) opaque += 1;
      }
      final image = await _decode(icon);
      expect(image.width, icon.width);
      expect(image.height, icon.height);
      image.dispose();
      decodedIcons += 1;
      if (opaque > 0) {
        iconsWithAlpha += 1;
        visibleAlphaPixels += opaque;
      }
    }

    detail.writeln(
      'platform=${android ? 'android' : Platform.operatingSystem}',
    );
    detail.writeln('handlers=${handlers.length}');
    detail.writeln('decodedIcons=$decodedIcons');
    detail.writeln('iconsWithAlpha=$iconsWithAlpha');
    detail.writeln('visibleAlphaPixels=$visibleAlphaPixels');
    debugPrint(
      'NATIVE_OPEN_WITH_COUNTS handlers=${handlers.length} '
      'decodedIcons=$decodedIcons iconsWithAlpha=$iconsWithAlpha '
      'visibleAlphaPixels=$visibleAlphaPixels',
    );

    expect(handlers, isNotEmpty);
    expect(decodedIcons, greaterThanOrEqualTo(1));
    expect(iconsWithAlpha, greaterThanOrEqualTo(1));
    expect(visibleAlphaPixels, greaterThan(0));
  });
}

Future<ui.Image> _decode(AppOpenWithIcon icon) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    icon.rgba,
    icon.width,
    icon.height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

// Public-API native consumer probe.
//
// The only flutter_design import is the public barrel
// `package:flutter_design/flutter_design.dart`: this fixture is a downstream
// consumer that adds a single path dependency and copies no runner sources.
// The native Windows plugin is pulled in transitively by the package and
// registers itself; nothing here reaches into `flutter_design/src`.
//
// It exercises the native plugin through the public platform adapters and
// writes evidence for the harness, which launches it hidden and reads the
// result files. It only queries: `openWith` is never called, so no handler
// application is launched.
//
// Evidence:
//   $FLUTTER_DESIGN_EVIDENCE_DIR/native-consumer-result.txt -> PASS|FAIL
//   $FLUTTER_DESIGN_EVIDENCE_DIR/native-consumer-detail.txt -> counts

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  runApp(const NativeConsumerProbeApp());
}

class NativeConsumerProbeApp extends StatefulWidget {
  const NativeConsumerProbeApp({super.key});

  @override
  State<NativeConsumerProbeApp> createState() => _NativeConsumerProbeAppState();
}

class _NativeConsumerProbeAppState extends State<NativeConsumerProbeApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_probe()));
  }

  Future<void> _probe() async {
    final evidenceDir =
        Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR'] ?? 'build';
    final detail = StringBuffer();
    var passed = false;
    try {
      // `app/windows_chrome` initialize resolves the top-level HWND and installs
      // the plugin's window subclass. A reply proves the plugin DLL is loaded
      // and registered through the generated plugin registrant. The plugin
      // answers WINDOW_NOT_READY until the runner has parented the Flutter view,
      // so that documented condition is retried a bounded number of times.
      const chromeChannel = MethodChannel(WindowsChromeContract.chromeChannel);
      var chromeAttempts = 0;
      bool? chromeInitialized;
      while (chromeAttempts < 10 && chromeInitialized != true) {
        chromeAttempts += 1;
        try {
          chromeInitialized = await chromeChannel.invokeMethod<bool>(
            'initialize',
          );
        } on PlatformException catch (error) {
          if (error.code != 'WINDOW_NOT_READY') rethrow;
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
      }

      // `app/windows_backdrop` is served by the same plugin.
      final backdrop = MethodChannelAppWindowsBackdropPlatform();
      final backdropSupported = await backdrop.isSupported();
      final wallpaper = await backdrop.wallpaperPath();

      // `app.standard/open_with` enumerates real shell handlers and extracts the
      // real RGBA icon; no handler is invoked.
      final fixture = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'flutter_design_consumer_probe.txt',
      );
      await fixture.writeAsString('FlutterDesign consumer probe');
      const openWith = MethodChannelAppOpenWithPlatform();
      final handlers = await openWith.queryHandlers(fixture.path);
      if (await fixture.exists()) await fixture.delete();

      var decodedIcons = 0;
      var iconsWithAlpha = 0;
      var visibleAlphaPixels = 0;
      for (final handler in handlers) {
        final icon = handler.icon;
        if (icon == null) continue;
        var opaque = 0;
        for (var index = 3; index < icon.rgba.length; index += 4) {
          if (icon.rgba[index] != 0) opaque += 1;
        }
        final image = await _decode(icon);
        image.dispose();
        decodedIcons += 1;
        if (opaque > 0) {
          iconsWithAlpha += 1;
          visibleAlphaPixels += opaque;
        }
      }

      detail
        ..writeln('platform=${Platform.operatingSystem}')
        ..writeln('chromeInitialized=${chromeInitialized == true}')
        ..writeln('chromeAttempts=$chromeAttempts')
        ..writeln('backdropSupported=$backdropSupported')
        ..writeln('wallpaperPresent=${wallpaper != null}')
        ..writeln('handlers=${handlers.length}')
        ..writeln('decodedIcons=$decodedIcons')
        ..writeln('iconsWithAlpha=$iconsWithAlpha')
        ..writeln('visibleAlphaPixels=$visibleAlphaPixels');
      passed =
          chromeInitialized == true &&
          handlers.isNotEmpty &&
          decodedIcons >= 1 &&
          iconsWithAlpha >= 1;
    } catch (error, stack) {
      detail
        ..writeln('error=$error')
        ..writeln('stack=$stack');
      passed = false;
    }

    final result = File('$evidenceDir/native-consumer-result.txt');
    await result.parent.create(recursive: true);
    await result.writeAsString(passed ? 'PASS' : 'FAIL');
    await File(
      '$evidenceDir/native-consumer-detail.txt',
    ).writeAsString(detail.toString());
    debugPrint('NATIVE_CONSUMER_PROBE\n$detail');
    if (Platform.isWindows) exit(passed ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    // The real public chrome widget is mounted so the fixture exercises the same
    // widget path a downstream app uses, not a bare channel call.
    return const MaterialApp(
      home: WindowChrome(
        title: 'FlutterDesign consumer probe',
        child: SizedBox.expand(),
      ),
    );
  }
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

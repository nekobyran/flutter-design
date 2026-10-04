import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final evidenceDir =
      Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR'] ?? 'build';
  binding.allTestsPassed.future.then((passed) async {
    final file = File('$evidenceDir/native-ratio-result.txt');
    await file.parent.create(recursive: true);
    await file.writeAsString(passed ? 'PASS' : 'FAIL');
  });

  testWidgets('native Windows split release, bounds and route restoration', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final boundary = GlobalKey();
    var width = 360.0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: RepaintBoundary(
          key: boundary,
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppAdaptiveMasterDetailLayout(
                masterWidth: width,
                masterKey: const ValueKey('native-master'),
                detailKey: const ValueKey('native-detail'),
                onMasterWidthChanged: (value) => setState(() => width = value),
                master: const Column(
                  children: [
                    AppMasterDetailPaneHeader(title: 'Master'),
                    Expanded(child: Center(child: Text('Master content'))),
                  ],
                ),
                detail: const Column(
                  children: [
                    AppMasterDetailPaneHeader(title: 'Detail'),
                    Expanded(child: Center(child: Text('Detail content'))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(
      const ValueKey('app-vertical-split-ratio-handle'),
    );
    final bar = find.byKey(const ValueKey('app-vertical-split-ratio-bar'));
    final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    final start = tester.getCenter(handle);
    await mouse.moveTo(start);
    await mouse.down(start);
    await mouse.moveBy(const Offset(24, 0));
    await tester.pump();
    final recognizedWidth = width;
    await mouse.moveBy(const Offset(64, 0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(width - recognizedWidth, closeTo(64, .01));
    expect(tester.getSize(bar).width, 12);

    Future<void> capture(String name) async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$evidenceDir/native-ratio-$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    await capture('active');
    await mouse.up();
    await tester.pumpAndSettle();
    expect(tester.getSize(bar).width, 4);
    await capture('released');

    // A stationary pointer and restored focus must not re-expand the bar.
    for (var visit = 0; visit < 2; visit++) {
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              const Scaffold(body: Center(child: Text('Covered page'))),
        ),
      );
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(tester.getSize(bar).width, 4);
    }
    await capture('returned');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.getSize(bar).width, 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    final master = find.byKey(const ValueKey('native-master'));
    final detail = find.byKey(const ValueKey('native-detail'));
    expect(
      tester.getSize(master).width / tester.getSize(detail).width,
      closeTo(1 / 6, .0001),
    );
    await capture('one-six');
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(master).width / tester.getSize(detail).width,
      closeTo(6, .0001),
    );
    await capture('six-one');
    await mouse.removePointer();
    expect(tester.takeException(), isNull);
  });
}

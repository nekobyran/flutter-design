import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final dir = Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR']!;
  binding.allTestsPassed.future.then(
    (passed) => File(
      '$dir/native-card-grid-result.txt',
    ).writeAsString(passed ? 'PASS' : 'FAIL'),
  );
  testWidgets('native showcase changes per-card width and restores uniform mode', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        home: RepaintBoundary(
          key: boundary,
          child: ControlTestPage(
            definition: controlCatalog.singleWhere(
              (entry) => entry.id == 'app-responsive-grid',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      final image =
          await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    final first = find.byKey(const ValueKey('sized-grid-demo-card-0'));
    final article = find.byKey(const ValueKey('sized-grid-demo-card-1'));
    final compactWidth = tester.getSize(first).width;
    final articleWidth = tester.getSize(article).width;
    expect(articleWidth, greaterThan(compactWidth));
    await capture('mixed-cards');
    final slider = find.byKey(const ValueKey('grid-preferred-width'));
    final track = tester.getRect(slider);
    await tester.tapAt(Offset(track.right - 25, track.center.dy));
    await tester.pumpAndSettle();
    final changedWidth = tester.getSize(article).width;
    expect(changedWidth, greaterThan(articleWidth));
    await capture('article-width-adjusted');
    await tester.tap(find.text('统一尺寸'));
    await tester.pumpAndSettle();
    expect(tester.getSize(first).width, tester.getSize(article).width);
    await capture('uniform-cards');
    expect(tester.takeException(), isNull);
    await File('$dir/card-grid-evidence.txt').writeAsString(
      'compactWidth=$compactWidth\narticleBefore=$articleWidth\narticleAfter=$changedWidth\n'
      'uniformWidth=${tester.getSize(first).width}\ncapture=RepaintBoundary\n',
    );
  });
}

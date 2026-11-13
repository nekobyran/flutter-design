import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const double _barLeftFraction = 0.35;
const double _barWidth = 40;

/// A retained, locally repainting primary-color bar. Updating [color] marks
/// only this RepaintBoundary dirty; the page and background are not rebuilt.
class _RetainedBarPainter extends CustomPainter {
  _RetainedBarPainter(this.color) : super(repaint: color);

  final ValueNotifier<Color> color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color.value);
  }

  @override
  bool shouldRepaint(covariant _RetainedBarPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _Frame {
  const _Frame(this.pixels, this.width, this.height);

  final Uint8List pixels;
  final int width;
  final int height;

  int red(int x, int y) => pixels[(y * width + x) * 4];

  int green(int x, int y) => pixels[(y * width + x) * 4 + 1];

  int blue(int x, int y) => pixels[(y * width + x) * 4 + 2];
}

/// Finds the strongest rising red edge near the painted bar. Outside the glass
/// this is the bar's hard edge; inside the glass the same edge is refracted.
int _redEdgeNear(_Frame frame, int y, int expectedX) {
  final from = (expectedX - 16).clamp(1, frame.width - 2);
  final to = (expectedX + 16).clamp(1, frame.width - 2);
  var bestX = -1;
  var bestDelta = 0;
  for (var x = from; x <= to; x++) {
    final delta = frame.red(x, y) - frame.red(x - 1, y);
    if (delta > bestDelta) {
      bestDelta = delta;
      bestX = x;
    }
  }
  return bestDelta >= 8 ? bestX : -1;
}

int _median(List<int> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final dir = Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR']!;
  binding.allTestsPassed.future.then(
    (passed) => File(
      '$dir/native-glass-result.txt',
    ).writeAsString(passed ? 'PASS' : 'FAIL'),
  );

  testWidgets('Windows fragment glass refracts a live single-mounted page', (
    tester,
  ) async {
    expect(Platform.isWindows, isTrue);
    await tester.runAsync(() => AppLiquidGlassPage.prewarm());

    final boundary = GlobalKey();
    var bodyBuilds = 0;
    final barColor = ValueNotifier<Color>(const Color(0xFFFF0000));
    addTearDown(barColor.dispose);
    final barPainter = _RetainedBarPainter(barColor);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: boundary,
          child: Material(
            type: MaterialType.transparency,
            child: AppLiquidGlassPage(
              body: LayoutBuilder(
                builder: (context, constraints) {
                  bodyBuilds++;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      const ColoredBox(color: Color(0xFF000000)),
                      Positioned(
                        left: constraints.maxWidth * _barLeftFraction,
                        top: 0,
                        bottom: 0,
                        width: _barWidth,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: barPainter,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              bottomNavigationBar: AppLiquidGlassBottomBar(
                destinations: const [
                  AppDestination('首页', Icons.home_outlined, Icons.home),
                  AppDestination('搜索', Icons.search_outlined, Icons.search),
                  AppDestination('设置', Icons.settings_outlined, Icons.settings),
                ],
                selectedIndex: 0,
                onDestinationSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }

    final barRect = tester.getRect(
      find.byKey(const ValueKey('app-liquid-glass-bottom-bar')),
    );
    expect(barRect.height, greaterThan(24));

    Future<_Frame> capture(String name) async {
      await tester.pump();
      final image =
          await (boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dir/$name.png').writeAsBytes(png!.buffer.asUint8List());
      final frame = _Frame(
        raw!.buffer.asUint8List(),
        image.width,
        image.height,
      );
      image.dispose();
      return frame;
    }

    final before = await capture('glass-primary-before');
    final bodyBuildsBeforeUpdate = bodyBuilds;
    expect(bodyBuildsBeforeUpdate, greaterThan(0));
    final expectedX = (before.width * _barLeftFraction).round();
    final top = barRect.top.round().clamp(1, before.height - 1);
    final bottom = barRect.bottom.round().clamp(1, before.height - 1);
    final referenceRows = [
      for (final offset in [12, 24, 36, 48])
        if (top - offset > 0) top - offset,
    ];
    final glassRows = [
      (top + 10).clamp(1, bottom - 1),
      (top + 18).clamp(1, bottom - 1),
      ((top + bottom) ~/ 2).clamp(1, bottom - 1),
      (bottom - 18).clamp(1, bottom - 1),
      (bottom - 10).clamp(1, bottom - 1),
    ];
    final referenceEdges = [
      for (final y in referenceRows) _redEdgeNear(before, y, expectedX),
    ].where((x) => x >= 0).toList();
    final glassEdges = [
      for (final y in glassRows) _redEdgeNear(before, y, expectedX),
    ].where((x) => x >= 0).toList();
    expect(
      referenceEdges,
      isNotEmpty,
      reason: 'The primary-color bar must be visible above the glass',
    );
    expect(
      glassEdges,
      isNotEmpty,
      reason: 'The primary-color bar must be visible through the glass',
    );
    final referenceEdge = _median(referenceEdges);
    final edgeOffset = glassEdges
        .map((x) => (x - referenceEdge).abs())
        .reduce((a, b) => a > b ? a : b);
    expect(
      edgeOffset,
      greaterThanOrEqualTo(1),
      reason:
          'The primary-color bar edge must shift inside the glass '
          '(reference=$referenceEdge, glass=$glassEdges)',
    );

    // Only the retained color-bar layer repaints; the page and body keep their
    // existing elements and state.
    barColor.value = const Color(0xFF00E5FF);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }
    final after = await capture('glass-primary-after');
    expect(after.pixels.length, before.pixels.length);
    expect(
      bodyBuilds,
      bodyBuildsBeforeUpdate,
      reason: 'The color update must not rebuild the background body',
    );
    // Inset by 30% of the bar height to stay inside the transparent capsule,
    // away from rounded-exterior pixels, and never count page content above it.
    final glassInterior = barRect.deflate(barRect.height * 0.3);
    final diffLeft = glassInterior.left.round().clamp(0, before.width - 1);
    final diffRight = glassInterior.right.round().clamp(
      diffLeft + 1,
      before.width,
    );
    final diffTop = glassInterior.top.round().clamp(0, before.height - 1);
    final diffBottom = glassInterior.bottom.round().clamp(
      diffTop + 1,
      before.height,
    );
    var changedGlassPixels = 0;
    for (var y = diffTop; y < diffBottom; y++) {
      for (var x = diffLeft; x < diffRight; x++) {
        final i = (y * before.width + x) * 4;
        if ((before.pixels[i] - after.pixels[i]).abs() > 8 ||
            (before.pixels[i + 1] - after.pixels[i + 1]).abs() > 8 ||
            (before.pixels[i + 2] - after.pixels[i + 2]).abs() > 8) {
          changedGlassPixels++;
        }
      }
    }
    expect(
      changedGlassPixels,
      greaterThan(200),
      reason:
          'Glass sampling must follow a retained local repaint without a '
          'page rebuild',
    );

    await File('$dir/capture-evidence.txt').writeAsString(
      'prewarm=public\n'
      'repaint=retained-bar-value-notifier\n'
      'barRect=${barRect.left.toStringAsFixed(1)},'
      '${barRect.top.toStringAsFixed(1)},'
      '${barRect.width.toStringAsFixed(1)}x'
      '${barRect.height.toStringAsFixed(1)}\n'
      'diffRegion=$diffLeft,$diffTop,'
      '${diffRight - diffLeft}x${diffBottom - diffTop}\n'
      'referenceEdge=$referenceEdge\n'
      'glassEdges=$glassEdges\n'
      'edgeOffset=$edgeOffset\n'
      'changedGlassPixels=$changedGlassPixels\n'
      'frame=${before.width}x${before.height}\n',
    );
  });

  testWidgets('native settings switches inherit check and close thumb icons', (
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
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SwitchListTile(
                      title: const Text('Enabled'),
                      value: true,
                      onChanged: (_) {},
                    ),
                    SwitchListTile(
                      title: const Text('Disabled'),
                      value: false,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final image =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '$dir/settings-switches.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final dir = Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR']!;
  binding.allTestsPassed.future.then(
    (passed) => File(
      '$dir/native-glass-result.txt',
    ).writeAsString(passed ? 'PASS' : 'FAIL'),
  );
  testWidgets('Windows shader refracts a live single-mounted page', (
    tester,
  ) async {
    final boundary = GlobalKey();
    var color = Colors.blue;
    late StateSetter change;
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: boundary,
          child: StatefulBuilder(
            builder: (context, setState) {
              change = setState;
              // Real pages are themed by Material; a bare Text outside any
              // Material inherits the red/yellow error style instead.
              return Material(
                type: MaterialType.transparency,
                child: AppLiquidGlassPage(
                  body: ColoredBox(
                    color: color,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const RepaintBoundary(
                          child: CustomPaint(
                            painter: _StripeBackdropPainter(),
                            child: SizedBox.expand(),
                          ),
                        ),
                        const Center(
                          child: DefaultTextStyle(
                            style: TextStyle(
                              color: Color(0xFF101317),
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                            ),
                            child: Text('Live background'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  bottomNavigationBar: AppLiquidGlassBottomBar(
                    destinations: const [
                      AppDestination('Home', Icons.home_outlined, Icons.home),
                      AppDestination(
                        'Settings',
                        Icons.settings_outlined,
                        Icons.settings,
                      ),
                    ],
                    selectedIndex: 0,
                    onDestinationSelected: (_) {},
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(find.byType(GlassTabBar), findsOneWidget);
    final renderer = find.byElementPredicate(
      (element) =>
          element is RenderObjectElement &&
          element.renderObject.runtimeType.toString() ==
              '_RenderLightweightGlass',
    );
    bool shaderReady() =>
        renderer.evaluate().isNotEmpty &&
        renderer.evaluate().every(
          (element) =>
              ((element as RenderObjectElement).renderObject as dynamic)
                  .shader !=
              null,
        );
    for (var i = 0; i < 120 && !shaderReady(); i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }
    expect(
      renderer,
      findsWidgets,
      reason:
          'Upstream standard quality must mount its lightweight glass renderer',
    );
    expect(
      shaderReady(),
      isTrue,
      reason: 'The upstream fragment shader must load before native capture',
    );
    var blurLayers = 0;
    void inspect(Layer layer) {
      if (layer is BackdropFilterLayer) blurLayers++;
      if (layer is ContainerLayer) {
        var child = layer.firstChild;
        while (child != null) {
          inspect(child);
          child = child.nextSibling;
        }
      }
    }

    await tester.pump(const Duration(milliseconds: 32));
    inspect(binding.renderViews.first.debugLayer!);
    expect(
      blurLayers,
      greaterThan(0),
      reason: 'Upstream glass must blur the live page',
    );
    Future<ui.Image> frame() async {
      await tester.pump();
      return (boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage(pixelRatio: 1);
    }

    Future<void> screenshot(String name) async {
      final image = await frame();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    }

    final firstImage = await frame();
    final firstPixels = await firstImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    final frameWidth = firstImage.width;
    final frameHeight = firstImage.height;
    firstImage.dispose();
    await screenshot('glass-blue');
    change(() => color = Colors.orange);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }
    final nextImage = await frame();
    final nextPixels = await nextImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    nextImage.dispose();
    expect(nextPixels, isNotNull);
    final before = firstPixels!.buffer.asUint8List();
    final after = nextPixels!.buffer.asUint8List();
    var changed = 0;
    for (
      var i = (frameHeight - 70) * frameWidth * 4;
      i < before.length && i < after.length;
      i += 4
    ) {
      if (before[i] != after[i] || before[i + 2] != after[i + 2]) changed++;
    }
    expect(
      changed,
      greaterThan(100),
      reason: 'Background sampler must update after color change',
    );
    await screenshot('glass-orange');
    await File('$dir/capture-evidence.txt').writeAsString(
      'shader=_RenderLightweightGlass\nquality=standard\nblurLayers=$blurLayers\nframe=${frameWidth}x$frameHeight\nchangedGlassPixels=$changed\n',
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

/// High-contrast diagonal stripes over a saturated wash. The stripes reach
/// the bottom edge so the navigation bar's glass has real detail to bend,
/// while the wash still carries the blue/orange backdrop change.
class _StripeBackdropPainter extends CustomPainter {
  const _StripeBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x59FFFFFF), Color(0x00000000)],
        ).createShader(rect),
    );
    const period = 48.0;
    const band = 26.0;
    final diagonal = size.height + size.width;
    final light = Paint()..color = const Color(0xE6F7FAFF);
    final dark = Paint()..color = const Color(0xD9070A0F);
    for (var offset = -size.height; offset < diagonal; offset += period) {
      final path = Path()
        ..moveTo(offset, size.height)
        ..lineTo(offset + band, size.height)
        ..lineTo(offset + band + size.height, 0)
        ..lineTo(offset + size.height, 0)
        ..close();
      canvas.save();
      canvas.clipRect(rect);
      canvas.drawPath(path, light);
      canvas.restore();
    }
    for (
      var offset = -size.height + band;
      offset < diagonal;
      offset += period
    ) {
      final path = Path()
        ..moveTo(offset, size.height)
        ..lineTo(offset + band, size.height)
        ..lineTo(offset + band + size.height, 0)
        ..lineTo(offset + size.height, 0)
        ..close();
      canvas.save();
      canvas.clipRect(rect);
      canvas.drawPath(path, dark);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StripeBackdropPainter oldDelegate) => false;
}

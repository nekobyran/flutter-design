import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

const Color _handlePrimary = Color(0xFFFF00FF);
const Color _handleIdle = Color(0xFF00FF7F);
const Color _detailInk = Color(0xFF000000);
const Color _masterInk = Color(0xFF203020);
const Color _backdropInk = Color(0xFF101010);

class _PixelScan {
  _PixelScan(this.width, this.data);

  final int width;
  final Uint8List data;

  int pixelAt(int x, int y) {
    final i = (y * width + x) * 4;
    // rawRgba stores R,G,B,A per pixel; toARGB32 packs A,R,G,B.
    return (data[i + 3] << 24) |
        (data[i] << 16) |
        (data[i + 1] << 8) |
        data[i + 2];
  }

  /// Horizontal extent and count of pixels matching [color] inside [region].
  (int left, int right, int count) scan(
    Rect region,
    Color color, {
    int tolerance = 12,
  }) {
    final target = color.toARGB32();
    final tr = (target >> 16) & 0xFF;
    final tg = (target >> 8) & 0xFF;
    final tb = target & 0xFF;
    int? left;
    int? right;
    var count = 0;
    for (var y = region.top.round(); y < region.bottom.round(); y++) {
      for (var x = region.left.round(); x < region.right.round(); x++) {
        final i = (y * width + x) * 4;
        if ((data[i] - tr).abs() <= tolerance &&
            (data[i + 1] - tg).abs() <= tolerance &&
            (data[i + 2] - tb).abs() <= tolerance) {
          count += 1;
          left = left == null || x < left ? x : left;
          right = right == null || x > right ? x : right;
        }
      }
    }
    return (left ?? -1, right ?? -1, count);
  }
}

Future<_PixelScan> _capture(WidgetTester tester, Key key) async {
  // Layer rasterization completes on the engine thread, so it has to run
  // outside the fake-async test zone.
  final capture = await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width;
    image.dispose();
    return (bytes: bytes, width: width);
  });
  expect(capture, isNotNull);
  expect(capture!.bytes, isNotNull);
  return _PixelScan(capture.width, capture.bytes!.buffer.asUint8List());
}

void main() {
  testWidgets(
    'right overscroll bar stays visible above the opaque detail surface',
    (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const captureKey = ValueKey('overscroll-capture');
      const masterKey = ValueKey('overscroll-master');
      const detailKey = ValueKey('overscroll-detail');
      var masterWidth = 400.0;

      await tester.pumpWidget(
        RepaintBoundary(
          key: captureKey,
          child: MaterialApp(
            theme: ThemeData(
              colorScheme: const ColorScheme.dark(
                primary: _handlePrimary,
                outlineVariant: _handleIdle,
              ),
            ),
            home: Scaffold(
              backgroundColor: _backdropInk,
              body: StatefulBuilder(
                builder: (context, setState) => AppAdaptiveMasterDetailLayout(
                  masterWidth: masterWidth,
                  masterKey: masterKey,
                  detailKey: detailKey,
                  masterColor: _masterInk,
                  detailColor: _detailInk,
                  onMasterWidthChanged: (value) =>
                      setState(() => masterWidth = value),
                  master: const SizedBox.expand(),
                  detail: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const contentWidth = 800.0;
      const extent = contentWidth - appVerticalSplitRatioHandleHitWidth;
      const maxMaster = extent * 6 / 7;
      final handle = find.byKey(
        const ValueKey('app-vertical-split-ratio-handle'),
      );
      expect(handle, findsOneWidget);

      final drag = await tester.startGesture(tester.getCenter(handle));
      await drag.moveBy(const Offset(24, 0));
      await tester.pump();
      await drag.moveBy(const Offset(2000, 0));
      await tester.pump(const Duration(milliseconds: 240));

      // Clamp geometry is unchanged: 6:1 split plus the 24dp handle slot.
      expect(masterWidth, closeTo(maxMaster, 0.5));
      expect(
        tester.getSize(find.byKey(masterKey)).width,
        closeTo(maxMaster, 0.5),
      );
      final detailRect = tester.getRect(find.byKey(detailKey));
      expect(
        detailRect.left,
        closeTo(maxMaster + appVerticalSplitRatioHandleHitWidth, 0.5),
      );
      expect(detailRect.width, closeTo(extent / 7, 0.5));

      // The bar is translated 24dp past the clamped slot, fully over the
      // opaque detail pane: only a handle layer painted above the detail can
      // show it here.
      final heldBarCenter =
          maxMaster + appVerticalSplitRatioHandleHitWidth / 2 + 24;
      expect(heldBarCenter, greaterThan(detailRect.left));
      final held = await _capture(tester, captureKey);
      final heldScan = held.scan(
        Rect.fromLTRB(heldBarCenter - 14, 240, heldBarCenter + 15, 360),
        _handlePrimary,
      );
      expect(
        heldScan.$3,
        greaterThan(120),
        reason: 'right overscroll bar must stay visible above the detail',
      );
      expect((heldScan.$1 + heldScan.$2) / 2, closeTo(heldBarCenter, 2.0));
      expect(heldScan.$2 - heldScan.$1 + 1, closeTo(12, 2));
      // The detail pane really is opaque where the bar overlaps.
      expect(held.pixelAt(heldBarCenter.round(), 240), _detailInk.toARGB32());

      await drag.up();
      await tester.pumpAndSettle();

      // Release springs the bar back to the clamped slot and drops it to the
      // idle shape, still fully painted.
      expect(masterWidth, closeTo(maxMaster, 0.5));
      final settledCenter = maxMaster + appVerticalSplitRatioHandleHitWidth / 2;
      final settled = await _capture(tester, captureKey);
      final settledScan = settled.scan(
        Rect.fromLTRB(settledCenter - 10, 240, settledCenter + 11, 360),
        _handleIdle,
      );
      // A 4dp bar centred on a fractional x offset antialiases its two edge
      // columns away, so roughly 174 pixels stay inside tolerance here. The
      // count only has to prove the resting bar is really painted.
      expect(settledScan.$3, greaterThan(120));
      expect(
        (settledScan.$1 + settledScan.$2) / 2,
        closeTo(settledCenter, 2.0),
      );
      expect(settledScan.$2 - settledScan.$1 + 1, closeTo(4, 2));
      final leftoverPrimary = settled.scan(
        const Rect.fromLTRB(0, 240, 800, 360),
        _handlePrimary,
      );
      expect(leftoverPrimary.$3, 0);
      expect(tester.takeException(), isNull);
    },
  );
}

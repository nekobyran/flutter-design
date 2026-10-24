import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _WireNode = ({List<int> children, bool slider, String value});

// Record the actual incremental packets, not just the final Dart tree. Windows
// AXTree rejects a packet if a serialized node cannot be reached from the root.
class _WireBinding extends AutomatedTestWidgetsFlutterBinding {
  final nodes = <int, _WireNode>{};
  final rejectedPackets = <Set<int>>[];

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() =>
      _WireBuilder(this);
}

class _WireBuilder implements ui.SemanticsUpdateBuilder {
  _WireBuilder(this.binding);

  final _WireBinding binding;
  final _delegate = ui.SemanticsUpdateBuilder();
  final _updated = <int>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #updateNode) {
      final args = invocation.namedArguments;
      final id = args[#id] as int;
      binding.nodes[id] = (
        children: List<int>.from(args[#childrenInTraversalOrder] as List<int>),
        slider: (args[#flags] as ui.SemanticsFlags).isSlider,
        value: args[#value] as String,
      );
      _updated.add(id);
      return Function.apply(
        _delegate.updateNode,
        invocation.positionalArguments,
        invocation.namedArguments,
      );
    }
    if (invocation.memberName == #updateCustomAction) {
      return Function.apply(
        _delegate.updateCustomAction,
        invocation.positionalArguments,
        invocation.namedArguments,
      );
    }
    return super.noSuchMethod(invocation);
  }

  @override
  ui.SemanticsUpdate build() {
    final reachable = <int>{};
    void visit(int id) {
      if (!reachable.add(id)) return;
      for (final child in binding.nodes[id]?.children ?? const <int>[]) {
        visit(child);
      }
    }

    visit(0);
    final orphanIds = _updated.difference(reachable);
    if (orphanIds.isNotEmpty) binding.rejectedPackets.add(orphanIds);
    return _delegate.build();
  }
}

Widget _host({
  required double value,
  ValueChanged<double>? onChanged,
  double min = 0,
  double max = 100,
  int? divisions,
  FocusNode? focusNode,
  Key? boundaryKey,
  TextDirection textDirection = TextDirection.ltr,
  TextScaler? textScaler,
  String Function(double value)? valueFormatter,
  TargetPlatform? platform,
}) {
  return MaterialApp(
    theme: ThemeData(
      platform: platform,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF3B82F6),
        brightness: Brightness.dark,
      ),
    ),
    home: Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Builder(
              builder: (context) {
                Widget content = SizedBox(
                  width: 320,
                  child: AppSlider(
                    value: value,
                    min: min,
                    max: max,
                    divisions: divisions,
                    focusNode: focusNode,
                    semanticLabel: '当前值',
                    valueFormatter: valueFormatter,
                    onChanged: onChanged,
                  ),
                );
                if (textDirection == TextDirection.rtl) {
                  content = Directionality(
                    textDirection: textDirection,
                    child: content,
                  );
                }
                if (textScaler != null) {
                  content = MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: textScaler),
                    child: content,
                  );
                }
                return boundaryKey == null
                    ? content
                    : RepaintBoundary(key: boundaryKey, child: content);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<({ByteData bytes, int width, double scale, Size size})> _captureCanvas(
  WidgetTester tester,
  Key key,
) async {
  final capture = await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width;
    image.dispose();
    return (
      bytes: bytes!,
      width: width,
      scale: width / boundary.size.width,
      size: boundary.size,
    );
  });
  return capture!;
}

Color _pixel(ByteData bytes, int width, int x, int y) {
  final offset = (y * width + x) * 4;
  return Color.fromARGB(
    bytes.getUint8(offset + 3),
    bytes.getUint8(offset),
    bytes.getUint8(offset + 1),
    bytes.getUint8(offset + 2),
  );
}

bool _near(Color actual, Color expected, {int tolerance = 8}) {
  int channel(double value) => (value * 255).round();
  return (channel(actual.r) - channel(expected.r)).abs() <= tolerance &&
      (channel(actual.g) - channel(expected.g)).abs() <= tolerance &&
      (channel(actual.b) - channel(expected.b)).abs() <= tolerance &&
      actual.a > 0.9;
}

SemanticsNode _sliderNode(WidgetTester tester) {
  // Semantics now lives on each view, so resolve the node through the
  // Slider's own render object instead of a single pipeline owner. The
  // Slider's focus wrapper also owns a node, so descend to the adjustable
  // slider node itself.
  SemanticsNode? found;
  void visit(SemanticsNode node) {
    if (found != null) return;
    if (node.getSemanticsData().flagsCollection.isSlider) {
      found = node;
      return;
    }
    node.visitChildren((child) {
      visit(child);
      return found == null;
    });
  }

  visit(tester.getSemantics(find.byType(Slider)));
  return found!;
}

void main() {
  final binding = _WireBinding();

  testWidgets('exposes the value, nodes and disabled state through semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _host(value: 40, divisions: 10, onChanged: (value) {}),
      );
      await tester.pumpAndSettle();

      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.divisions, 10);
      expect(slider.value, 40);
      final node = _sliderNode(tester);
      expect(find.bySemanticsLabel('当前值'), findsOneWidget);
      expect(node.value, '40');
      expect(
        node.getSemanticsData().flagsCollection.isEnabled,
        ui.Tristate.isTrue,
      );

      await tester.pumpWidget(_host(value: 40, divisions: 10));
      await tester.pumpAndSettle();
      final disabledNode = _sliderNode(tester);
      expect(disabledNode.value, '40');
      expect(
        disabledNode.getSemanticsData().flagsCollection.isEnabled,
        ui.Tristate.isFalse,
      );
      expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
      await tester.drag(find.byType(AppSlider), const Offset(40, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('drag and arrow keys move by one node', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final values = <double>[];
    await tester.pumpWidget(
      _host(value: 50, divisions: 10, focusNode: focus, onChanged: values.add),
    );
    await tester.pumpAndSettle();

    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(values, isNotEmpty);
    expect(values.last, closeTo(60, 0.001));

    values.clear();
    await tester.drag(find.byType(AppSlider), const Offset(64, 0));
    await tester.pumpAndSettle();
    expect(values, isNotEmpty);
    expect(values.last, greaterThan(60));
    expect(tester.takeException(), isNull);
  });

  testWidgets('paints a pill track, ticks and the value inside the thumb', (
    tester,
  ) async {
    const boundaryKey = ValueKey('app-slider-boundary');
    await tester.pumpWidget(
      _host(
        value: 50,
        divisions: 10,
        boundaryKey: boundaryKey,
        onChanged: (value) {},
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(AppSlider));
    final scheme = Theme.of(context).colorScheme;
    final canvas = await _captureCanvas(tester, boundaryKey);
    Color pixel(int x, int y) => _pixel(canvas.bytes, canvas.width, x, y);
    bool near(Color actual, Color expected, {int tolerance = 8}) =>
        _near(actual, expected, tolerance: tolerance);
    final centerY = tester.getSize(find.byType(Slider)).height ~/ 2;

    // A pill fills the full 32 px height; the old Material line only filled
    // the middle few pixels.
    expect(near(pixel(10, centerY - 13), scheme.primary), isTrue);
    expect(near(pixel(10, centerY + 13), scheme.primary), isTrue);
    // Sample between tick marks: a tick mark would blend onSurfaceVariant
    // into the track and make this pixel probe flaky.
    expect(
      near(pixel(300, centerY - 5), scheme.surfaceContainerHighest),
      isTrue,
    );

    // The node at 30% is painted on the inactive track.
    final tick = pixel(102, centerY);
    expect(near(tick, scheme.onSurfaceVariant, tolerance: 90), isTrue);
    expect(near(tick, scheme.surfaceContainerHighest, tolerance: 15), isFalse);

    // The value is painted in the thumb: count primary glyph pixels inside
    // the small circle instead of relying on a canvas-only golden.
    var textPixels = 0;
    for (var x = 150; x <= 170; x++) {
      for (var y = centerY - 8; y <= centerY + 8; y++) {
        final color = pixel(x, y);
        if (near(color, scheme.primary, tolerance: 45) &&
            !near(color, scheme.onPrimary, tolerance: 20)) {
          textPixels++;
        }
      }
    }
    expect(textPixels, greaterThan(10));
  });

  testWidgets('keeps the thumb inside the pill at both ends and in RTL', (
    tester,
  ) async {
    const boundaryKey = ValueKey('app-slider-ends');
    ColorScheme schemeOf() =>
        Theme.of(tester.element(find.byType(AppSlider))).colorScheme;
    var centerY = 0;

    // Measure the painted thumb circle as a whole. The value glyph is painted
    // over the thumb centre, so probing a fixed row can land on a glyph box
    // instead of the thumb fill.
    ({int left, int top, int right, int bottom}) thumbBox(
      ByteData bytes,
      int width,
      int height,
      Color thumbColor,
    ) {
      var left = width;
      var top = height;
      var right = -1;
      var bottom = -1;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (!_near(_pixel(bytes, width, x, y), thumbColor)) {
            continue;
          }
          if (x < left) left = x;
          if (x > right) right = x;
          if (y < top) top = y;
          if (y > bottom) bottom = y;
        }
      }
      return (left: left, top: top, right: right, bottom: bottom);
    }

    void expectThumbInside(
      ByteData bytes,
      int width,
      int height,
      Color thumbColor, {
      required bool atEnd,
    }) {
      final box = thumbBox(bytes, width, height, thumbColor);
      final reason = 'thumb $box in ${width}x$height';
      expect(box.right, greaterThanOrEqualTo(2), reason: reason);
      expect(box.left, greaterThanOrEqualTo(1), reason: reason);
      expect(box.right, lessThanOrEqualTo(width - 2), reason: reason);
      expect(box.top, greaterThanOrEqualTo(1), reason: reason);
      expect(box.bottom, lessThanOrEqualTo(height - 2), reason: reason);
      // The thumb reaches its end of the track, inset by its own radius.
      if (atEnd) {
        expect(box.right, greaterThanOrEqualTo(width - 6), reason: reason);
      } else {
        expect(box.left, lessThanOrEqualTo(6), reason: reason);
      }
      // The circle is filled with the thumb colour above the value glyph.
      final interior = _pixel(
        bytes,
        width,
        (box.left + box.right) ~/ 2,
        box.top + 2,
      );
      expect(_near(interior, thumbColor), isTrue, reason: reason);
    }

    await tester.pumpWidget(
      _host(value: 0, boundaryKey: boundaryKey, onChanged: (value) {}),
    );
    await tester.pumpAndSettle();
    var canvas = await _captureCanvas(tester, boundaryKey);
    var scheme = schemeOf();
    centerY = tester.getSize(find.byType(Slider)).height ~/ 2;
    expect(
      _near(_pixel(canvas.bytes, canvas.width, 7, centerY), scheme.onPrimary),
      isTrue,
    );
    expectThumbInside(
      canvas.bytes,
      canvas.width,
      canvas.size.height.round(),
      scheme.onPrimary,
      atEnd: false,
    );
    // The painted pill spans the full width while the thumb is inset: the
    // inactive track still reaches the right edge.
    expect(
      _near(
        _pixel(canvas.bytes, canvas.width, 312, centerY),
        scheme.surfaceContainerHighest,
      ),
      isTrue,
    );

    await tester.pumpWidget(
      _host(value: 100, boundaryKey: boundaryKey, onChanged: (value) {}),
    );
    await tester.pumpAndSettle();
    canvas = await _captureCanvas(tester, boundaryKey);
    scheme = schemeOf();
    expectThumbInside(
      canvas.bytes,
      canvas.width,
      canvas.size.height.round(),
      scheme.onPrimary,
      atEnd: true,
    );
    expect(
      _near(_pixel(canvas.bytes, canvas.width, 7, centerY), scheme.primary),
      isTrue,
    );

    await tester.pumpWidget(
      _host(
        value: 0,
        boundaryKey: boundaryKey,
        textDirection: TextDirection.rtl,
        onChanged: (value) {},
      ),
    );
    await tester.pumpAndSettle();
    canvas = await _captureCanvas(tester, boundaryKey);
    scheme = schemeOf();
    expectThumbInside(
      canvas.bytes,
      canvas.width,
      canvas.size.height.round(),
      scheme.onPrimary,
      atEnd: true,
    );
  });

  testWidgets('system text scaling grows the thumb and pill track', (
    tester,
  ) async {
    const boundaryKey = ValueKey('app-slider-scaled');
    await tester.pumpWidget(
      _host(
        value: 50,
        boundaryKey: boundaryKey,
        textScaler: const TextScaler.linear(2),
        onChanged: (value) {},
      ),
    );
    await tester.pumpAndSettle();
    final canvas = await _captureCanvas(tester, boundaryKey);
    final scheme = Theme.of(tester.element(find.byType(AppSlider))).colorScheme;
    // The default 32 px pill leaves y=7 outside the rounded cap at x=16; the
    // scaled track is taller and covers it.
    expect(
      _near(_pixel(canvas.bytes, canvas.width, 16, 7), scheme.primary),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile keeps a 48 dp touch target and desktop stays compact', (
    tester,
  ) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(value: 50, platform: TargetPlatform.android, onChanged: values.add),
    );
    await tester.pumpAndSettle();
    final mobileRect = tester.getRect(find.byType(Slider));
    expect(mobileRect.height, greaterThanOrEqualTo(48));
    await tester.tapAt(
      Offset(mobileRect.left + mobileRect.width * .75, mobileRect.top + 4),
    );
    await tester.pumpAndSettle();
    expect(values, isNotEmpty);
    expect(values.last, greaterThan(50));

    await tester.pumpWidget(
      _host(value: 50, platform: TargetPlatform.windows, onChanged: values.add),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Slider)).height, 32);
  });

  testWidgets('long media timestamps stay inside the grown thumb', (
    tester,
  ) async {
    const boundaryKey = ValueKey('app-slider-long-label');
    await tester.pumpWidget(
      _host(
        value: 50,
        boundaryKey: boundaryKey,
        valueFormatter: (value) => '1:23:45',
        onChanged: (value) {},
      ),
    );
    await tester.pumpAndSettle();
    final canvas = await _captureCanvas(tester, boundaryKey);
    final scheme = Theme.of(tester.element(find.byType(AppSlider))).colorScheme;
    final height = tester.getSize(find.byType(Slider)).height.round();
    final centerY = height ~/ 2;

    // The glyph sits on top of the thumb circle. Pick the row with the most
    // onPrimary pixels for the horizontal edges, then use the circle's center
    // column for the vertical edges.
    var widestRow = centerY;
    var widestCount = -1;
    for (var y = 4; y < height - 4; y++) {
      var count = 0;
      for (var x = 100; x < 220; x++) {
        if (_near(
          _pixel(canvas.bytes, canvas.width, x, y),
          scheme.onPrimary,
          tolerance: 25,
        )) {
          count++;
        }
      }
      if (count > widestCount) {
        widestCount = count;
        widestRow = y;
      }
    }
    var thumbLeft = -1;
    var thumbRight = -1;
    for (var x = 100; x < 220; x++) {
      if (_near(
        _pixel(canvas.bytes, canvas.width, x, widestRow),
        scheme.onPrimary,
        tolerance: 25,
      )) {
        if (thumbLeft < 0) thumbLeft = x;
        thumbRight = x;
      }
    }
    final thumbCenterX = (thumbLeft + thumbRight) / 2;
    var thumbTop = -1;
    var thumbBottom = -1;
    for (var y = 0; y < height; y++) {
      if (_near(
        _pixel(canvas.bytes, canvas.width, thumbCenterX.round(), y),
        scheme.onPrimary,
        tolerance: 25,
      )) {
        if (thumbTop < 0) thumbTop = y;
        thumbBottom = y;
      }
    }
    final thumbCenterY = (thumbTop + thumbBottom) / 2;
    final thumbRadius = (thumbRight - thumbLeft) > (thumbBottom - thumbTop)
        ? (thumbRight - thumbLeft) / 2
        : (thumbBottom - thumbTop) / 2;
    var inside = 0;
    var outside = 0;
    // The active track is also primary colored and fills the left half of the
    // thumb box, so only the right half can contain glyph pixels alone.
    for (var x = thumbCenterX.ceil(); x <= thumbRight; x++) {
      for (var y = thumbTop; y <= thumbBottom; y++) {
        final color = _pixel(canvas.bytes, canvas.width, x, y);
        if (!_near(color, scheme.primary, tolerance: 40) ||
            _near(color, scheme.onPrimary, tolerance: 25)) {
          continue;
        }
        inside++;
        final dx = x - thumbCenterX;
        final dy = y - thumbCenterY;
        if (dx * dx + dy * dy > (thumbRadius + 0.5) * (thumbRadius + 0.5)) {
          outside++;
        }
      }
    }
    expect(inside, greaterThan(8));
    expect(outside, 0);
    expect(thumbRight - thumbLeft, greaterThan(40));
    expect(
      _near(_pixel(canvas.bytes, canvas.width, 16, 6), scheme.primary),
      isTrue,
    );
  });

  for (final modal in [false, true]) {
    testWidgets('keeps keyboard and reachable slider semantics in '
        '${modal ? 'a dialog' : 'a pushed page'}', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final semantics = tester.ensureSemantics();
      final focus = FocusNode();
      addTearDown(focus.dispose);
      try {
        binding.nodes.clear();
        binding.rejectedPackets.clear();
        final key = GlobalKey<NavigatorState>();
        var value = .3;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: key,
            home: const Scaffold(body: Text('home')),
          ),
        );
        await tester.pumpAndSettle();

        Widget slider() => StatefulBuilder(
          builder: (context, setState) => AppSlider(
            focusNode: focus,
            value: value,
            divisions: 10,
            semanticLabel: '缩放',
            onChanged: (next) => setState(() => value = next),
          ),
        );

        if (modal) {
          showAppMaterialDialog<void>(
            key.currentContext!,
            builder: (context) =>
                Material(child: SizedBox(width: 400, child: slider())),
          );
        } else {
          key.currentState!.push<void>(
            MaterialPageRoute(builder: (context) => Scaffold(body: slider())),
          );
        }
        await tester.pumpAndSettle();
        expect(binding.rejectedPackets, isEmpty);
        expect(binding.nodes.values.any((node) => node.slider), isTrue);
        expect(binding.nodes.values.any((node) => node.value == '0.3'), isTrue);

        focus.requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(value, closeTo(.4, .001));

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(Slider)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await gesture.moveBy(const Offset(80, 0));
        await tester.pump(const Duration(milliseconds: 300));
        expect(binding.rejectedPackets, isEmpty);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(value, greaterThan(.4));
        if (!modal) {
          key.currentState!.pop();
          await tester.pumpAndSettle();
          expect(find.text('home'), findsOneWidget);
        }
        expect(binding.rejectedPackets, isEmpty);
      } finally {
        semantics.dispose();
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}

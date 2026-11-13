import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Samples the live page behind a glass surface.
///
/// The page body is wrapped in a repaint boundary. Whenever its layer subtree
/// is recomposited (including retained child layers that move or repaint on
/// their own), only the rectangle behind the glass (plus a small refraction
/// margin) is rasterized through its [OffsetLayer]; the full page is never
/// read back. Captures are throttled and coalesced so scrolling stays smooth
/// while the glass keeps following the content beneath it.
class LiquidGlassBackgroundController extends ChangeNotifier {
  final GlobalKey boundaryKey = GlobalKey(
    debugLabel: 'liquid-glass-background',
  );

  /// Fast enough to follow scrolls, slow enough to avoid a readback per frame.
  static const Duration _captureInterval = Duration(milliseconds: 40);
  static const double _samplePadding = 30;

  ui.Image? _texture;
  ui.Image? _retired;
  Offset _sampleOrigin = Offset.zero;
  Size _sampleScale = const Size(1, 1);

  Rect _barRect = Rect.zero;
  Rect _sampleRect = Rect.zero;
  double _pixelRatio = 1;

  bool _dirty = true;
  bool _capturing = false;
  bool _scheduled = false;
  bool _disposed = false;
  Timer? _throttle;
  DateTime _lastCapture = DateTime.fromMillisecondsSinceEpoch(0);

  /// Latest captured background texture, or null before the first capture.
  ui.Image? get texture => _texture;

  /// Where the glass rectangle starts inside [texture], in normalized units.
  Offset get sampleOrigin => _sampleOrigin;

  /// Size of the glass rectangle inside [texture], in normalized units.
  Size get sampleScale => _sampleScale;

  /// Called when the page's layer subtree is re-composited (including
  /// retained child layers that repaint independently of the boundary).
  void handleBackgroundChanged() {
    if (_disposed) return;
    _dirty = true;
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _captureIfNeeded();
    });
  }

  /// Reports where the glass sits inside the sampled page, in page-local
  /// coordinates. Called after layout whenever the bar may have moved.
  void updateGeometry(RenderBox barBox, {required double pixelRatio}) {
    if (_disposed) return;
    final boundary = _boundary;
    if (boundary == null || !boundary.attached || !boundary.hasSize) return;
    if (!barBox.attached || !barBox.hasSize) return;

    final barOrigin = barBox.localToGlobal(Offset.zero);
    final localOrigin = boundary.globalToLocal(barOrigin);
    final barRect = localOrigin & barBox.size;
    final sampleRect = barRect
        .inflate(_samplePadding)
        .intersect(Offset.zero & boundary.size);
    _pixelRatio = pixelRatio;
    if (sampleRect == _sampleRect && barRect == _barRect) return;
    if (sampleRect.isEmpty) return;

    _barRect = barRect;
    _sampleRect = sampleRect;
    _dirty = true;
    _captureIfNeeded();
  }

  RenderLiquidGlassBackground? get _boundary {
    final object = boundaryKey.currentContext?.findRenderObject();
    return object is RenderLiquidGlassBackground ? object : null;
  }

  void _captureIfNeeded() {
    if (_disposed || _capturing || !_dirty) return;
    if (_sampleRect.isEmpty || _barRect.isEmpty) return;

    final wait = _captureInterval - DateTime.now().difference(_lastCapture);
    if (wait > Duration.zero) {
      _throttle ??= Timer(wait, () {
        _throttle = null;
        _captureIfNeeded();
      });
      return;
    }

    final layer = _boundary?._captureLayer;
    if (layer == null) return;
    _dirty = false;
    _capturing = true;
    _lastCapture = DateTime.now();
    _capture(layer, _sampleRect, _barRect);
  }

  Future<void> _capture(
    _LiquidGlassSamplingLayer layer,
    Rect sampleRect,
    Rect barRect,
  ) async {
    ui.Image? image;
    try {
      image = await layer.capture(sampleRect, pixelRatio: _pixelRatio);
    } catch (_) {
      // Rendering backends without scene readback keep the painted fallback.
    }
    _capturing = false;
    if (_disposed) {
      image?.dispose();
      return;
    }
    if (image != null) {
      final previous = _texture;
      _texture = image;
      _sampleOrigin = Offset(
        (barRect.left - sampleRect.left) / sampleRect.width,
        (barRect.top - sampleRect.top) / sampleRect.height,
      );
      _sampleScale = Size(
        barRect.width / sampleRect.width,
        barRect.height / sampleRect.height,
      );
      notifyListeners();
      if (previous != null) {
        // Keep one generation alive for pictures rasterized this frame.
        _retired?.dispose();
        _retired = previous;
      }
    }
    if (_dirty) _captureIfNeeded();
  }

  @override
  void dispose() {
    _disposed = true;
    _throttle?.cancel();
    _throttle = null;
    _texture?.dispose();
    _texture = null;
    _retired?.dispose();
    _retired = null;
    super.dispose();
  }
}

/// Exposes the page's glass controller to the floating bar.
class LiquidGlassScope extends InheritedWidget {
  const LiquidGlassScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final LiquidGlassBackgroundController controller;

  static LiquidGlassBackgroundController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LiquidGlassScope>()
        ?.controller;
  }

  @override
  bool updateShouldNotify(LiquidGlassScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Repaint boundary that reports layer recomposition and exposes its layer for
/// partial scene capture. Using [RenderRepaintBoundary] means the subtree is
/// retained and only rebuilds its scene when its own content changes.
class LiquidGlassBackgroundBoundary extends SingleChildRenderObjectWidget {
  const LiquidGlassBackgroundBoundary({
    super.key,
    required this.onChanged,
    required super.child,
  });

  final VoidCallback onChanged;

  @override
  RenderLiquidGlassBackground createRenderObject(BuildContext context) {
    return RenderLiquidGlassBackground(onChanged);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLiquidGlassBackground renderObject,
  ) {
    renderObject.onChanged = onChanged;
  }
}

class RenderLiquidGlassBackground extends RenderRepaintBoundary {
  RenderLiquidGlassBackground(this._onChanged);

  VoidCallback _onChanged;

  set onChanged(VoidCallback value) {
    _onChanged = value;
    final current = layer;
    if (current is _LiquidGlassSamplingLayer) current.onChanged = value;
  }

  _LiquidGlassSamplingLayer? get _captureLayer =>
      layer as _LiquidGlassSamplingLayer?;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant OffsetLayer? oldLayer,
  }) {
    final sampling = oldLayer is _LiquidGlassSamplingLayer
        ? oldLayer
        : _LiquidGlassSamplingLayer(_onChanged);
    sampling.onChanged = _onChanged;
    return sampling;
  }
}

/// Reports retained-layer recomposition without polling. [addToScene] only
/// runs when this layer or one of its descendants is dirty, and capture-scene
/// construction is suppressed so `toImage` cannot recursively notify.
class _LiquidGlassSamplingLayer extends OffsetLayer {
  _LiquidGlassSamplingLayer(this._onChanged);

  VoidCallback _onChanged;
  bool _capturing = false;

  set onChanged(VoidCallback value) => _onChanged = value;

  Future<ui.Image> capture(Rect bounds, {required double pixelRatio}) {
    // OffsetLayer.toImage builds its scene synchronously before awaiting.
    _capturing = true;
    try {
      return toImage(bounds, pixelRatio: pixelRatio);
    } finally {
      _capturing = false;
    }
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    super.addToScene(builder);
    if (!_capturing) _onChanged();
  }
}

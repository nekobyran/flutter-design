import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

@JS('window')
external _Window get _window;

extension type _Window(JSObject _) implements JSObject {
  external int get innerHeight;
  external _VisualViewport get visualViewport;
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

extension type _VisualViewport(JSObject _) implements JSObject {
  external double get height;
  external double get scale;
  external void addEventListener(String type, JSFunction listener);
  external void removeEventListener(String type, JSFunction listener);
}

// The embedded Flutter dimensions provider reports no keyboard insets. Observe
// the obscured part of the layout viewport, cancelling native pinch scaling.
class WebViewportInsets extends ValueNotifier<double> {
  WebViewportInsets() : super(0) {
    _onResize = ((JSAny? _) => _update()).toJS;
    _viewport = _window.visualViewport;
    _window.addEventListener('resize', _onResize);
    _viewport.addEventListener('resize', _onResize);
    _update();
  }

  late final JSFunction _onResize;
  late final _VisualViewport _viewport;

  void _update() {
    value = math
        .max(0, _window.innerHeight - _viewport.height * _viewport.scale)
        .roundToDouble();
  }

  @override
  void dispose() {
    _window.removeEventListener('resize', _onResize);
    _viewport.removeEventListener('resize', _onResize);
    super.dispose();
  }
}

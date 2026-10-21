import 'dart:async';
import 'dart:js_interop';

@JS('window')
external _Window get _window;

extension type _Window(JSObject _) implements JSObject {
  external _Document get document;
  // ignore: non_constant_identifier_names
  external JSAny? get flutter_inappwebview;
  external JSAny? open([String url, String target, String features]);
}

extension type _Document(JSObject _) implements JSObject {
  external _Element createElement(String tagName);
  external _Element get head;
}

extension type _Element(JSObject _) implements JSObject {
  external void setAttribute(String name, String value);
  external void appendChild(_Element child);
  external void addEventListener(String type, JSFunction listener);
}

Completer<void>? _webSupportLoadedCompleter;

Future<void> ensurePlatformWebSupportLoaded() {
  if (_webSupportLoadedCompleter != null) {
    return _webSupportLoadedCompleter!.future;
  }
  final completer = Completer<void>();
  _webSupportLoadedCompleter = completer;

  try {
    if (_window.flutter_inappwebview != null) {
      completer.complete();
      return completer.future;
    }

    final script = _window.document.createElement('script');
    script.setAttribute(
      'src',
      'assets/packages/flutter_inappwebview_web/assets/web/web_support.js',
    );

    void onLoad(JSAny? _) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }

    void onError(JSAny? _) {
      _webSupportLoadedCompleter = null;
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('加载 Web 支持脚本失败: web_support.js 无法访问'),
        );
      }
    }

    script.addEventListener('load', onLoad.toJS);
    script.addEventListener('error', onError.toJS);
    _window.document.head.appendChild(script);
  } catch (e) {
    _webSupportLoadedCompleter = null;
    if (!completer.isCompleted) {
      completer.completeError(e);
    }
  }

  return completer.future;
}

Future<String?> checkPlatformWebViewAvailability() async => null;

bool isPlatformSupported() => true;

Future<void> openPlatformSystemBrowser(Uri url) async {
  _window.open(url.toString(), '_blank');
}

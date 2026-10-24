import 'dart:js_interop';

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator(JSObject _) implements JSObject {
  external String get userAgent;
}

String currentWebUserAgent() => _navigator.userAgent;

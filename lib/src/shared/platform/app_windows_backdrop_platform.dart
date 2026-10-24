import 'dart:async';

import 'package:flutter/services.dart';

abstract interface class AppWindowsBackdropPlatform {
  Stream<bool> get activeChanges;

  Future<bool> isSupported();

  /// Arms the native window material.
  ///
  /// [dark] is the *application's* effective brightness. The native tint and the
  /// caption glyph theme are derived from it, so it must not be replaced by the
  /// system preference: a light app on a dark desktop would otherwise get a dark
  /// material tint, which reads as a black filter over light content.
  Future<bool> setEnabled(bool enabled, {bool dark = false});

  /// Absolute path of the active desktop wallpaper, or null when the desktop
  /// does not expose one.
  Future<String?> wallpaperPath();
}

final class MethodChannelAppWindowsBackdropPlatform
    implements AppWindowsBackdropPlatform {
  MethodChannelAppWindowsBackdropPlatform() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const MethodChannel _channel = MethodChannel('app/windows_backdrop');
  final StreamController<bool> _activeController =
      StreamController<bool>.broadcast();

  @override
  Stream<bool> get activeChanges => _activeController.stream;

  Future<void> _handleMethodCall(MethodCall call) async {
    if (call.method != 'activeChanged' || call.arguments is! bool) return;
    _activeController.add(call.arguments as bool);
  }

  @override
  Future<bool> isSupported() async {
    return await _channel.invokeMethod<bool>('isSupported') ?? false;
  }

  @override
  Future<bool> setEnabled(bool enabled, {bool dark = false}) async {
    return await _channel.invokeMethod<bool>('setEnabled', <String, Object?>{
          'enabled': enabled,
          'dark': dark,
        }) ??
        false;
  }

  @override
  Future<String?> wallpaperPath() async {
    final path = await _channel.invokeMethod<String>('wallpaperPath');
    return (path == null || path.isEmpty) ? null : path;
  }

  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _activeController.close();
  }
}

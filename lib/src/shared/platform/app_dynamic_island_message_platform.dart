import 'package:flutter/services.dart';

const appDynamicIslandMessageChannel = 'app.standard/dynamic_island_message';

class AppDynamicIslandExternalMessage {
  const AppDynamicIslandExternalMessage({
    required this.title,
    required this.message,
    this.appName = 'Luma UI Lab',
    this.duration = const Duration(seconds: 5),
  });

  final String appName;
  final String title;
  final String message;
  final Duration duration;

  Map<String, Object?> toPlatformMessage() => <String, Object?>{
    'appName': appName,
    'title': title,
    'message': message,
    'durationMs': duration.inMilliseconds,
  };
}

abstract interface class AppDynamicIslandMessagePlatform {
  Future<bool> isSupported();

  Future<bool> hasOverlayPermission();

  /// Opens platform settings when Android's "display over other apps" access is
  /// still missing. Windows returns immediately because no equivalent user grant
  /// is required for an app-owned topmost tool window.
  Future<bool> requestOverlayPermission();

  Future<void> showExternal(AppDynamicIslandExternalMessage message);

  Future<void> hideExternal();
}

final class AppDynamicIslandMessagePlatformException implements Exception {
  const AppDynamicIslandMessagePlatformException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() =>
      'AppDynamicIslandMessagePlatformException($code): $message';
}

final class MethodChannelAppDynamicIslandMessagePlatform
    implements AppDynamicIslandMessagePlatform {
  const MethodChannelAppDynamicIslandMessagePlatform();

  static const MethodChannel _channel = MethodChannel(
    appDynamicIslandMessageChannel,
  );

  @override
  Future<bool> isSupported() => _invokeBool('isSupported');

  @override
  Future<bool> hasOverlayPermission() => _invokeBool('hasOverlayPermission');

  @override
  Future<bool> requestOverlayPermission() =>
      _invokeBool('requestOverlayPermission');

  @override
  Future<void> showExternal(AppDynamicIslandExternalMessage message) async {
    try {
      await _channel.invokeMethod<void>('show', message.toPlatformMessage());
    } on PlatformException catch (error) {
      throw AppDynamicIslandMessagePlatformException(
        code: error.code,
        message: error.message ?? error.code,
      );
    } on MissingPluginException {
      throw const AppDynamicIslandMessagePlatformException(
        code: 'UNSUPPORTED_PLATFORM',
        message: '当前平台没有应用外灵动岛消息窗口。',
      );
    }
  }

  @override
  Future<void> hideExternal() async {
    try {
      await _channel.invokeMethod<void>('hide');
    } on PlatformException catch (error) {
      throw AppDynamicIslandMessagePlatformException(
        code: error.code,
        message: error.message ?? error.code,
      );
    } on MissingPluginException {
      throw const AppDynamicIslandMessagePlatformException(
        code: 'UNSUPPORTED_PLATFORM',
        message: '当前平台没有应用外灵动岛消息窗口。',
      );
    }
  }

  Future<bool> _invokeBool(String method) async {
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException catch (error) {
      throw AppDynamicIslandMessagePlatformException(
        code: error.code,
        message: error.message ?? error.code,
      );
    } on MissingPluginException {
      return false;
    }
  }
}

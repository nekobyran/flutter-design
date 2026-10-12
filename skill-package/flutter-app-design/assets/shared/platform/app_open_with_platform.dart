import 'package:flutter/services.dart';

class AppOpenWithIcon {
  const AppOpenWithIcon({
    required this.rgba,
    required this.width,
    required this.height,
  });

  final Uint8List rgba;
  final int width;
  final int height;

  static AppOpenWithIcon? fromPlatformMessage(Object? value) {
    if (value == null) return null;
    if (value is! Map<Object?, Object?>) {
      throw const FormatException('Open-with icon must be a map.');
    }
    final rgba = value['rgba'];
    final width = value['width'];
    final height = value['height'];
    if (rgba is! Uint8List ||
        width is! int ||
        height is! int ||
        width <= 0 ||
        height <= 0) {
      throw const FormatException('Open-with icon metadata is invalid.');
    }
    if (rgba.length != width * height * 4) {
      throw const FormatException('Open-with icon byte length is invalid.');
    }
    return AppOpenWithIcon(rgba: rgba, width: width, height: height);
  }
}

class AppOpenWithEntry {
  const AppOpenWithEntry({
    required this.id,
    required this.label,
    this.detail,
    this.icon,
  });

  final String id;
  final String label;
  final String? detail;
  final AppOpenWithIcon? icon;

  static AppOpenWithEntry fromPlatformMessage(Object? value) {
    if (value is! Map<Object?, Object?>) {
      throw const FormatException('Open-with handler must be a map.');
    }
    final id = value['id'];
    final label = value['label'];
    final detail = value['detail'];
    if (id is! String || id.isEmpty || label is! String || label.isEmpty) {
      throw const FormatException('Open-with handler id/label is invalid.');
    }
    if (detail != null && detail is! String) {
      throw const FormatException('Open-with handler detail is invalid.');
    }
    return AppOpenWithEntry(
      id: id,
      label: label,
      detail: detail as String?,
      icon: AppOpenWithIcon.fromPlatformMessage(value['icon']),
    );
  }
}

abstract interface class AppOpenWithPlatform {
  Future<List<AppOpenWithEntry>> queryHandlers(String path);

  Future<void> openWith(String path, AppOpenWithEntry handler);
}

final class AppOpenWithPlatformException implements Exception {
  const AppOpenWithPlatformException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => 'AppOpenWithPlatformException($code): $message';
}

final class MethodChannelAppOpenWithPlatform implements AppOpenWithPlatform {
  const MethodChannelAppOpenWithPlatform();

  static const MethodChannel _channel = MethodChannel('app.standard/open_with');

  @override
  Future<List<AppOpenWithEntry>> queryHandlers(String path) async {
    try {
      final result = await _channel.invokeMethod<Object?>(
        'queryHandlers',
        <String, Object?>{'path': path},
      );
      if (result is! List<Object?>) {
        throw const FormatException('Open-with handler list is invalid.');
      }
      return result
          .map(AppOpenWithEntry.fromPlatformMessage)
          .toList(growable: false);
    } on PlatformException catch (error) {
      throw AppOpenWithPlatformException(
        code: error.code,
        message: error.message ?? error.code,
      );
    } on MissingPluginException {
      throw const AppOpenWithPlatformException(
        code: 'UNSUPPORTED_PLATFORM',
        message: '当前平台尚未提供可打开应用枚举。',
      );
    }
  }

  @override
  Future<void> openWith(String path, AppOpenWithEntry handler) async {
    try {
      await _channel.invokeMethod<void>('openWith', <String, Object?>{
        'path': path,
        'handlerId': handler.id,
      });
    } on PlatformException catch (error) {
      throw AppOpenWithPlatformException(
        code: error.code,
        message: error.message ?? error.code,
      );
    } on MissingPluginException {
      throw const AppOpenWithPlatformException(
        code: 'UNSUPPORTED_PLATFORM',
        message: '当前平台尚未提供定向打开能力。',
      );
    }
  }
}

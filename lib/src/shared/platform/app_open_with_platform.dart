import 'package:flutter/services.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart'
    show AppOpenWithEntry, AppOpenWithPlatform, AppOpenWithPlatformException;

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
      return result.map(_entryFromPlatformMessage).toList(growable: false);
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

  static AppOpenWithEntry _entryFromPlatformMessage(Object? value) {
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
    return AppOpenWithEntry(id: id, label: label, detail: detail as String?);
  }
}

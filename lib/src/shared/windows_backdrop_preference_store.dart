import 'dart:convert';
import 'dart:io';

abstract interface class WindowsBackdropPreferenceStore {
  Future<bool?> readEnabled();

  Future<void> writeEnabled(bool enabled);
}

final class FileWindowsBackdropPreferenceStore
    implements WindowsBackdropPreferenceStore {
  FileWindowsBackdropPreferenceStore({String? baseDirectory})
      : _baseDirectory = baseDirectory ?? _defaultBaseDirectory();

  static const String _fileName = 'settings.json';
  static const String _key = 'windowsBackdropEnabled';

  final String? _baseDirectory;

  static String? _defaultBaseDirectory() {
    if (!Platform.isWindows) return null;
    final root =
        Platform.environment['LOCALAPPDATA'] ?? Platform.environment['APPDATA'];
    if (root == null || root.trim().isEmpty) return null;
    return '$root${Platform.pathSeparator}FlutterDesign';
  }

  File? get _file {
    final base = _baseDirectory;
    if (base == null || base.isEmpty) return null;
    return File('$base${Platform.pathSeparator}$_fileName');
  }

  @override
  Future<bool?> readEnabled() async {
    final file = _file;
    if (file == null || !await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) return null;
    final value = decoded[_key];
    return value is bool ? value : null;
  }

  @override
  Future<void> writeEnabled(bool enabled) async {
    final file = _file;
    if (file == null) return;
    await file.parent.create(recursive: true);

    final values = <String, dynamic>{};
    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) values.addAll(decoded);
      } on FormatException {
        // Replace corrupt preference content with the canonical object.
      }
    }
    values[_key] = enabled;
    await file.writeAsString(jsonEncode(values), flush: true);
  }
}

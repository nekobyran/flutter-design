import 'dart:io';

import 'package:flutter/foundation.dart';

@immutable
class AppFileEntry {
  const AppFileEntry({
    required this.path,
    required this.name,
    required this.isDirectory,
    this.size,
    this.modified,
  });

  final String path;
  final String name;
  final bool isDirectory;
  final int? size;
  final DateTime? modified;
}

abstract interface class AppFileBrowserPlatform {
  Future<String> initialDirectory();

  Future<List<String>> rootDirectories();

  Future<List<AppFileEntry>> listDirectory(String path);

  String? parentDirectory(String path);
}

final class IoAppFileBrowserPlatform implements AppFileBrowserPlatform {
  const IoAppFileBrowserPlatform();

  @override
  Future<String> initialDirectory() async {
    for (final candidate in _initialCandidates()) {
      if (candidate == null || candidate.isEmpty) continue;
      if (await _isReadableDirectory(candidate)) return candidate;
    }
    return Directory.current.path;
  }

  @override
  Future<List<String>> rootDirectories() async {
    final roots = <String>[];
    if (Platform.isWindows) {
      for (var code = 65; code <= 90; code++) {
        final path = '${String.fromCharCode(code)}:\\';
        if (await _isReadableDirectory(path)) roots.add(path);
      }
    } else if (Platform.isAndroid) {
      for (final path in const ['/storage/emulated/0', '/sdcard', '/storage']) {
        if (await _isReadableDirectory(path) && !roots.contains(path)) {
          roots.add(path);
        }
      }
    } else {
      roots.add('/');
    }

    for (final fallback in [
      Directory.systemTemp.path,
      Directory.current.path,
    ]) {
      if (await _isReadableDirectory(fallback) && !roots.contains(fallback)) {
        roots.add(fallback);
      }
    }
    final initial = await initialDirectory();
    if (!roots.contains(initial)) roots.add(initial);
    return roots;
  }

  @override
  Future<List<AppFileEntry>> listDirectory(String path) async {
    final directory = Directory(path);
    final entities = await directory.list(followLinks: false).toList();
    final entries = <AppFileEntry>[];
    for (final entity in entities) {
      try {
        final stat = await entity.stat();
        entries.add(
          AppFileEntry(
            path: entity.path,
            name: _basename(entity.path),
            isDirectory: stat.type == FileSystemEntityType.directory,
            size: stat.type == FileSystemEntityType.file ? stat.size : null,
            modified: stat.modified,
          ),
        );
      } on FileSystemException {
        // A directory can change while it is being enumerated. Skip stale rows.
      }
    }
    entries.sort((a, b) {
      if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return entries;
  }

  @override
  String? parentDirectory(String path) {
    final current = Directory(path);
    final parent = current.parent.path;
    if (parent == current.path) return null;
    return parent;
  }

  Future<bool> _isReadableDirectory(String path) async {
    try {
      final directory = Directory(path);
      if (!await directory.exists()) return false;
      await directory.list(followLinks: false).take(1).toList();
      return true;
    } on FileSystemException {
      return false;
    }
  }

  Iterable<String?> _initialCandidates() sync* {
    if (Platform.isAndroid) {
      yield '/storage/emulated/0';
      yield '/sdcard';
    }
    if (Platform.isWindows) yield Platform.environment['USERPROFILE'];
    yield Platform.environment['HOME'];
    yield Directory.current.path;
  }

  static String _basename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final trimmed = normalized.endsWith('/') && normalized.length > 1
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
    final index = trimmed.lastIndexOf('/');
    return index >= 0 ? trimmed.substring(index + 1) : trimmed;
  }
}

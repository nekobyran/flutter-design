import 'dart:convert';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

/// Thrown when the platform save dialog is dismissed without writing a file.
class AppRulesExportCancelled implements Exception {
  const AppRulesExportCancelled();

  @override
  String toString() => '已取消导出。';
}

/// Result of writing the complete rules bundle through a platform boundary.
class AppRulesExportResult {
  const AppRulesExportResult({
    required this.destination,
    required this.isBrowserDownload,
  });

  final String destination;
  final bool isBrowserDownload;
}

abstract interface class AppRulesExporter {
  Future<AppRulesExportResult> exportJson({
    required String fileName,
    required String contents,
  });
}

/// Uses the platform save dialog: ACTION_CREATE_DOCUMENT on Android, a native
/// Save As dialog on desktop, and a browser download on Web.
AppRulesExporter createAppRulesExporter() => const PlatformAppRulesExporter();

class PlatformAppRulesExporter implements AppRulesExporter {
  const PlatformAppRulesExporter();

  @override
  Future<AppRulesExportResult> exportJson({
    required String fileName,
    required String contents,
  }) async {
    final stem = fileName.toLowerCase().endsWith('.json')
        ? fileName.substring(0, fileName.length - 5)
        : fileName;
    final destination = await FileSaver.instance.saveAs(
      name: stem,
      bytes: Uint8List.fromList(utf8.encode(contents)),
      fileExtension: 'json',
      mimeType: MimeType.json,
      dialogTitle: '导出 FlutterDesign 规则 bundle',
    );
    if (destination == null || destination.isEmpty) {
      throw const AppRulesExportCancelled();
    }
    return AppRulesExportResult(
      destination: kIsWeb ? fileName : destination,
      isBrowserDownload: kIsWeb,
    );
  }
}

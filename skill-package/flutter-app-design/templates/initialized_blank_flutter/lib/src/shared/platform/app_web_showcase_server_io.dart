import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Serves the built Flutter Web showcase from the native application process.
///
/// The server is bound to loopback only. Callers can read [address] to display
/// or share the live URL, and [stop] releases the listener during app shutdown.
abstract final class AppWebShowcaseServer {
  static const int defaultPreferredPort = 18765;
  static const int _portAttempts = 8;

  static final ValueNotifier<Uri?> address = ValueNotifier<Uri?>(null);

  static HttpServer? _server;
  static Directory? _webRoot;
  static Future<void>? _starting;

  static Future<void> start({
    int preferredPort = defaultPreferredPort,
    Object? webRoot,
  }) {
    final active = _server;
    if (active != null) return Future<void>.value();
    final pending = _starting;
    if (pending != null) return pending;

    final starting = _start(
      preferredPort: preferredPort,
      webRoot: webRoot == null ? null : webRoot as Directory,
    );
    _starting = starting;
    return starting.whenComplete(() {
      if (identical(_starting, starting)) _starting = null;
    });
  }

  static Future<void> _start({
    required int preferredPort,
    Directory? webRoot,
  }) async {
    final root = webRoot?.absolute ?? _resolveWebRoot();
    if (root == null || !File(_join(root.path, 'index.html')).existsSync()) {
      debugPrint(
        'AppWebShowcaseServer: no built Web showcase found. '
        'Run the Windows/Web build command first.',
      );
      return;
    }

    final server = await _bind(preferredPort);
    _server = server;
    _webRoot = root;
    address.value = Uri(
      scheme: 'http',
      host: InternetAddress.loopbackIPv4.address,
      port: server.port,
      path: '/',
    );
    server.listen(_handleRequest, onError: (_, _) {});
  }

  static Future<void> stop() async {
    final server = _server;
    _server = null;
    _webRoot = null;
    address.value = null;
    await server?.close(force: true);
  }

  static Future<HttpServer> _bind(int preferredPort) async {
    if (preferredPort <= 0) {
      return HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    }

    SocketException? lastError;
    for (var offset = 0; offset < _portAttempts; offset++) {
      try {
        return await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          preferredPort + offset,
        );
      } on SocketException catch (error) {
        lastError = error;
      }
    }

    try {
      return await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    } on SocketException {
      throw StateError(
        'Unable to bind the local Web showcase server: '
        '${lastError?.message ?? 'unknown socket error'}',
      );
    }
  }

  static Directory? _resolveWebRoot() {
    final executableDirectory = File(Platform.resolvedExecutable).parent;
    final candidates = <Directory>[
      Directory(_join(executableDirectory.path, 'web')),
      Directory(_join(executableDirectory.path, 'data', 'web')),
    ];

    var cursor = executableDirectory;
    for (var depth = 0; depth < 8; depth++) {
      candidates.add(Directory(_join(cursor.path, 'build', 'web')));
      final parent = cursor.parent;
      if (parent.path == cursor.path) break;
      cursor = parent;
    }

    candidates.add(Directory(_join(Directory.current.path, 'build', 'web')));

    for (final candidate in candidates) {
      if (File(_join(candidate.path, 'index.html')).existsSync()) {
        return candidate.absolute;
      }
    }
    return null;
  }

  static Future<void> _handleRequest(HttpRequest request) async {
    final root = _webRoot;
    final response = request.response;
    if (root == null) {
      response.statusCode = HttpStatus.serviceUnavailable;
      await response.close();
      return;
    }

    if (request.method != 'GET' && request.method != 'HEAD') {
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      return;
    }

    final file = _resolveFile(root, request.uri);
    if (file == null) {
      response.statusCode = HttpStatus.notFound;
      response.headers.contentType = ContentType.text;
      response.write('Web showcase asset not found.');
      await response.close();
      return;
    }

    response.statusCode = HttpStatus.ok;
    response.headers.contentType = ContentType.parse(_mimeType(file.path));
    response.headers.set(
      'cache-control',
      _isNoCachePath(request.uri.path) ? 'no-cache' : 'public, max-age=3600',
    );
    response.headers.set('x-content-type-options', 'nosniff');
    response.contentLength = file.lengthSync();
    if (request.method == 'GET') {
      await response.addStream(file.openRead());
    }
    await response.close();
  }

  static File? _resolveFile(Directory root, Uri uri) {
    late final String decodedPath;
    try {
      decodedPath = Uri.decodeComponent(uri.path.isEmpty ? '/' : uri.path);
    } on FormatException {
      return null;
    }

    final segments = decodedPath
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
    if (segments.any(
      (segment) =>
          segment == '..' || segment.contains('\\') || segment.contains(':'),
    )) {
      return null;
    }

    final relativePath = segments.join(Platform.pathSeparator);
    final requested = File(
      relativePath.isEmpty
          ? _join(root.path, 'index.html')
          : _join(root.path, relativePath),
    );
    if (requested.existsSync()) return requested;

    final hasFileExtension = segments.isNotEmpty && segments.last.contains('.');
    return hasFileExtension ? null : File(_join(root.path, 'index.html'));
  }

  static bool _isNoCachePath(String path) {
    return path == '/' ||
        path.endsWith('/index.html') ||
        path.endsWith('/flutter_service_worker.js') ||
        path.endsWith('/flutter_bootstrap.js');
  }

  static String _mimeType(String path) {
    final extension = path.split('.').last.toLowerCase();
    return switch (extension) {
      'html' => 'text/html; charset=utf-8',
      'js' || 'mjs' => 'text/javascript; charset=utf-8',
      'json' => 'application/json; charset=utf-8',
      'css' => 'text/css; charset=utf-8',
      'wasm' => 'application/wasm',
      'svg' => 'image/svg+xml',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'ico' => 'image/x-icon',
      'ttf' => 'font/ttf',
      'otf' => 'font/otf',
      'woff' => 'font/woff',
      'woff2' => 'font/woff2',
      'map' => 'application/json',
      'bin' || 'data' => 'application/octet-stream',
      _ => 'application/octet-stream',
    };
  }

  static String _join(String first, String second, [String? third]) {
    final parts = <String>[first, second, ?third];
    return parts.where((part) => part.isNotEmpty).join(Platform.pathSeparator);
  }
}

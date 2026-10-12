import 'dart:convert';
import 'dart:io';

import 'package:flutter_design/src/shared/platform/app_web_showcase_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory webRoot;
  late HttpClient client;

  setUp(() async {
    webRoot = await Directory.systemTemp.createTemp('flutter_design_web_');
    await File(
      '${webRoot.path}${Platform.pathSeparator}index.html',
    ).writeAsString(
      '<!doctype html><html><body><div id="app">Luma UI Lab</div></body></html>',
    );
    await File(
      '${webRoot.path}${Platform.pathSeparator}main.dart.js',
    ).writeAsString('console.log("Luma UI Lab");');
    client = HttpClient();
  });

  tearDown(() async {
    await AppWebShowcaseServer.stop();
    client.close(force: true);
    await webRoot.delete(recursive: true);
  });

  test(
    'serves the built Web showcase from loopback with correct MIME types',
    () async {
      await AppWebShowcaseServer.start(webRoot: webRoot, preferredPort: 0);
      final address = AppWebShowcaseServer.address.value;
      expect(address, isNotNull);
      expect(address!.host, InternetAddress.loopbackIPv4.address);
      expect(address.port, greaterThan(0));

      final index = await _request(client, address);
      expect(index.statusCode, HttpStatus.ok);
      expect(index.contentType, 'text/html');
      expect(index.body, contains('Luma UI Lab'));

      final script = await _request(client, address.resolve('main.dart.js'));
      expect(script.statusCode, HttpStatus.ok);
      expect(script.contentType, 'text/javascript');
      expect(script.body, contains('console.log'));

      final routeFallback = await _request(client, address.resolve('settings'));
      expect(routeFallback.statusCode, HttpStatus.ok);
      expect(routeFallback.body, contains('Luma UI Lab'));
    },
  );

  test('rejects encoded Windows path traversal', () async {
    await AppWebShowcaseServer.start(webRoot: webRoot, preferredPort: 0);
    final address = AppWebShowcaseServer.address.value!;

    final response = await _request(
      client,
      address.replace(path: '/%2E%2E%5Cpubspec.yaml'),
    );

    expect(response.statusCode, HttpStatus.notFound);
  });

  test('stop releases the address and listener', () async {
    await AppWebShowcaseServer.start(webRoot: webRoot, preferredPort: 0);
    final address = AppWebShowcaseServer.address.value!;

    await AppWebShowcaseServer.stop();

    expect(AppWebShowcaseServer.address.value, isNull);
    await expectLater(
      _request(client, address),
      throwsA(isA<SocketException>()),
    );
  });
}

Future<({int statusCode, String contentType, String body})> _request(
  HttpClient client,
  Uri uri,
) async {
  final request = await client.getUrl(uri);
  final response = await request.close();
  final body = await utf8.decoder.bind(response).join();
  return (
    statusCode: response.statusCode,
    contentType: response.headers.contentType?.mimeType ?? '',
    body: body,
  );
}

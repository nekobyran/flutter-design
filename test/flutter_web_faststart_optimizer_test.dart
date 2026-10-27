import 'dart:io';

import 'package:flutter_design/web_faststart.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlutterWebFastStartOptimizer', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync(
        'flutter_design_faststart_',
      );
      _writeFixture(tempRoot);
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    test(
      'applies v2 shell, preload and non-blocking first-frame handoff',
      () async {
        final optimizer = FlutterWebFastStartOptimizer();

        final first = await optimizer.optimize(
          FlutterWebFastStartOptions(
            projectRoot: tempRoot.path,
            criticalAssets: const <String>['assets/logo.png'],
          ),
        );

        expect(
          first['changedFiles'],
          equals(<String>['web/index.html', 'web/flutter_bootstrap.js']),
        );
        expect(
          first['criticalAssets'],
          equals(<String>['assets/assets/logo.png']),
        );
        expect(
          (first['bootstrap']
              as Map<String, Object?>)['criticalAssetsBlockRunApp'],
          isFalse,
        );

        final index = File(
          _join(tempRoot.path, 'web', 'index.html'),
        ).readAsStringSync();
        final bootstrap = File(
          _join(tempRoot.path, 'web', 'flutter_bootstrap.js'),
        ).readAsStringSync();

        expect(index, contains('flutter-design-faststart:head-begin'));
        expect(
          index.indexOf('<base href='),
          lessThan(index.indexOf('flutter-design-faststart:head-begin')),
        );
        expect(
          index,
          contains(
            '<link rel="preload" href="assets/assets/logo.png" '
            'as="image" fetchpriority="high">',
          ),
        );
        expect(index, contains('<script>{{flutter_bootstrap_js}}</script>'));
        expect(index, isNot(contains('src="flutter_bootstrap.js"')));
        expect(index, contains('flutter-faststart-wave-track'));
        expect(index, contains('flutter-faststart-wave'));
        expect(index, contains('--flutter-faststart-surface'));
        expect(index, contains('--flutter-faststart-on-surface'));
        expect(index, contains('--flutter-faststart-primary'));
        expect(index, contains('flutter-faststart-rotate'));
        expect(RegExp('<meta name="viewport"').allMatches(index), hasLength(1));
        expect(
          index,
          contains('width=device-width, initial-scale=1.0, maximum-scale=5.0'),
        );
        expect(index, isNot(contains('user-scalable=no')));
        expect(index, contains('width: 100vw; height: 100dvh'));
        expect(index, contains('flutter-view textarea, flutter-view input'));
        expect(
          index,
          contains(
            '<div id="flutter-design-host"></div>\n'
            '<div id="flutter-faststart-shell"',
          ),
        );

        expect(bootstrap, contains('flutter-design-faststart:bootstrap-v2'));
        expect(bootstrap, contains('"flutter-first-frame"'));
        expect(bootstrap, contains('firstContentfulPaintMs'));
        expect(bootstrap, contains('flutterFirstFrameMs'));
        expect(bootstrap, contains('shellRemovedMs'));
        expect(bootstrap, contains('criticalAssetsBlockRunApp: false'));
        expect(
          bootstrap,
          contains(
            'hostElement: document.querySelector("#flutter-design-host")',
          ),
        );

        final runAppOffset = bootstrap.indexOf('await appRunner.runApp()');
        final assetWaitOffset = bootstrap.indexOf(
          'await flutterDesignCriticalAssetsFuture',
        );
        expect(runAppOffset, greaterThanOrEqualTo(0));
        expect(assetWaitOffset, greaterThan(runAppOffset));

        final startup = first['mainStartup'] as Map<String, Object?>;
        expect(startup['runAppLine'], 5);
        expect(startup['blockingAwaits'], hasLength(1));

        final second = await optimizer.optimize(
          FlutterWebFastStartOptions(
            projectRoot: tempRoot.path,
            criticalAssets: const <String>['assets/logo.png'],
          ),
        );
        expect(second['changedFiles'], isEmpty);
      },
    );

    test(
      'font preloads match Flutter fetch and stay unique on update',
      () async {
        File(
          _join(tempRoot.path, 'assets', 'body.ttf'),
        ).writeAsBytesSync([0, 1]);
        final optimizer = FlutterWebFastStartOptimizer();
        final options = FlutterWebFastStartOptions(
          projectRoot: tempRoot.path,
          criticalAssets: const ['assets/body.ttf'],
        );
        await optimizer.optimize(options);
        final repeated = await optimizer.optimize(options);
        final index = File(
          _join(tempRoot.path, 'web', 'index.html'),
        ).readAsStringSync();
        expect(
          '<link rel="preload" href="assets/assets/body.ttf" '
                  'as="fetch" crossorigin>'
              .allMatches(index),
          hasLength(1),
        );
        expect(index, isNot(contains('as="font"')));
        expect(repeated['changedFiles'], isEmpty);
      },
    );

    test(
      'preload observation preserves engine consumption and runApp',
      () async {
        await FlutterWebFastStartOptimizer().optimize(
          FlutterWebFastStartOptions(
            projectRoot: tempRoot.path,
            criticalAssets: const <String>['assets/logo.png'],
          ),
        );
        final bootstrapFile = File(
          _join(tempRoot.path, 'web', 'flutter_bootstrap.js'),
        );
        bootstrapFile.writeAsStringSync(
          bootstrapFile
              .readAsStringSync()
              .replaceAll('{{flutter_js}}', '')
              .replaceAll('{{flutter_build_config}}', ''),
        );
        final harness = File.fromUri(
          Directory.current.uri.resolve(
            'test/fixtures/web_faststart_preload_runtime.mjs',
          ),
        );
        for (final mode in ['pending', 'complete']) {
          final result = await Process.run('node', [
            harness.path,
            bootstrapFile.path,
            mode,
          ]);
          expect(
            result.exitCode,
            0,
            reason: '${result.stdout}\n${result.stderr}',
          );
          expect(result.stdout, contains('preload-observer-runtime:passed'));
        }
      },
    );

    test('upgrades an owned v1 bootstrap to v2', () async {
      final bootstrapFile =
          File(_join(tempRoot.path, 'web', 'flutter_bootstrap.js'))
            ..writeAsStringSync(
              '// flutter-design-faststart:bootstrap-v1\nlegacy();\n',
            );

      final report = await FlutterWebFastStartOptimizer().optimize(
        FlutterWebFastStartOptions(projectRoot: tempRoot.path),
      );

      expect(report['changedFiles'], contains('web/flutter_bootstrap.js'));
      expect(
        bootstrapFile.readAsStringSync(),
        contains('flutter-design-faststart:bootstrap-v2'),
      );
    });

    test('refuses an unknown custom bootstrap', () async {
      File(
        _join(tempRoot.path, 'web', 'flutter_bootstrap.js'),
      ).writeAsStringSync('customLoader();\n');

      expect(
        () => FlutterWebFastStartOptimizer().optimize(
          FlutterWebFastStartOptions(projectRoot: tempRoot.path),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}

void _writeFixture(Directory root) {
  File(_join(root.path, 'pubspec.yaml'))
    ..createSync(recursive: true)
    ..writeAsStringSync(
      'name: faststart_fixture\n'
      'environment:\n'
      '  sdk: ^3.12.0\n'
      'dependencies:\n'
      '  flutter:\n'
      '    sdk: flutter\n'
      'flutter:\n'
      '  uses-material-design: true\n',
    );

  File(_join(root.path, 'web', 'index.html'))
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '<!doctype html><html><head>'
      '<base href="\$FLUTTER_BASE_HREF">'
      '<meta name="viewport" content="width=980, user-scalable=no">'
      '</head><body>'
      '<script>{{flutter_bootstrap_js}}</script>'
      '</body></html>',
    );

  File(_join(root.path, 'assets', 'logo.png'))
    ..createSync(recursive: true)
    ..writeAsStringSync('fixture');

  File(_join(root.path, 'lib', 'main.dart'))
    ..createSync(recursive: true)
    ..writeAsStringSync(
      "import 'package:flutter/widgets.dart';\n"
      'Future<void> main() async {\n'
      '  WidgetsFlutterBinding.ensureInitialized();\n'
      '  await Future<void>.delayed(Duration.zero);\n'
      '  runApp(const SizedBox());\n'
      '}\n',
    );
}

String _join(String first, String second, [String? third]) {
  var current = first + Platform.pathSeparator + second;
  if (third != null) {
    current += Platform.pathSeparator + third;
  }
  return current;
}

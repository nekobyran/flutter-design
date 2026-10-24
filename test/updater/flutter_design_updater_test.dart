import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../bin/src/flutter_design_updater.dart';

void main() {
  late Directory fixture;
  late Directory upstream;
  late Directory consumer;

  setUp(() {
    fixture = Directory(
      '${Directory.current.path}/.tmp/updater-test-'
      '${DateTime.now().microsecondsSinceEpoch}',
    )..createSync(recursive: true);
    upstream = Directory('${fixture.path}/upstream')..createSync();
    consumer = Directory('${fixture.path}/consumer')..createSync();
    File(
      '${upstream.path}/pubspec.yaml',
    ).writeAsStringSync('name: flutter_design\nversion: 1.0.0\n');
    File('${consumer.path}/pubspec.yaml').writeAsStringSync(
      'name: consumer\n'
      'dependencies:\n'
      '  flutter:\n'
      '    sdk: flutter\n',
    );
  });

  tearDown(() {
    if (fixture.existsSync()) {
      fixture.deleteSync(recursive: true);
    }
  });

  void writeDeclaredPubspec(String dependencyPath) {
    File('${consumer.path}/pubspec.yaml').writeAsStringSync(
      'name: consumer\n'
      'dependencies:\n'
      '  flutter:\n'
      '    sdk: flutter\n'
      '  flutter_design:\n'
      '    path: $dependencyPath\n',
    );
  }

  void writePackageConfig(String resolvedRoot) {
    final dartTool = Directory('${consumer.path}/.dart_tool')
      ..createSync(recursive: true);
    File('${dartTool.path}/package_config.json').writeAsStringSync(
      jsonEncode(<String, Object?>{
        'configVersion': 2,
        'packages': <Object?>[
          <String, Object?>{
            'name': 'flutter_design',
            'rootUri': Uri.directory(resolvedRoot).toString(),
            'packageUri': 'lib/',
          },
        ],
      }),
    );
  }

  void writeTemplateUpdater(String output) {
    final skill = Directory('${upstream.path}/skill-package/flutter-app-design')
      ..createSync(recursive: true);
    Directory('${skill.path}/tools').createSync(recursive: true);
    File(
      '${skill.path}/tools/update_standard_template.ps1',
    ).writeAsStringSync(output);
  }

  test('reports current when Pub resolves the upstream checkout', () async {
    writeDeclaredPubspec(upstream.path);
    writePackageConfig(upstream.path);

    final result = await FlutterDesignUpdater(
      projectRoot: consumer.path,
      packageRoot: upstream.path,
    ).run(syncTemplate: false, runPubGet: false);

    expect(result.dependencyState, 'current');
    expect(result.dependencyChanged, isFalse);
    expect(result.pubGetCompleted, isFalse);
  });

  test('reports fork without touching a consumer-resolved copy', () async {
    final other = Directory('${fixture.path}/other')..createSync();
    writeDeclaredPubspec(other.path);
    writePackageConfig(other.path);
    final original = File('${consumer.path}/pubspec.yaml').readAsStringSync();

    final result = await FlutterDesignUpdater(
      projectRoot: consumer.path,
      packageRoot: upstream.path,
    ).run(syncTemplate: false, runPubGet: false);

    expect(result.dependencyState, 'fork');
    expect(result.dependencyChanged, isFalse);
    expect(File('${consumer.path}/pubspec.yaml').readAsStringSync(), original);
    expect(result.templateProjects, 0);
  });

  test('dry run reports the missing dependency without writing', () async {
    const original =
        'name: consumer\n'
        'dependencies:\n'
        '  flutter:\n'
        '    sdk: flutter\n';

    final result = await FlutterDesignUpdater(
      projectRoot: consumer.path,
      packageRoot: upstream.path,
    ).run(dryRun: true, syncTemplate: false, runPubGet: false);

    expect(result.dependencyState, 'added');
    expect(result.dependencyChanged, isTrue);
    expect(result.dryRun, isTrue);
    expect(result.pubGetCompleted, isFalse);
    expect(File('${consumer.path}/pubspec.yaml').readAsStringSync(), original);
  });

  test(
    'rejects NeedsBaseline instead of reporting a successful sync',
    () async {
      writeDeclaredPubspec(upstream.path);
      writePackageConfig(upstream.path);
      writeTemplateUpdater(
        'Write-Output \'[{"Project":"x","NeedsBaseline":true,'
        '"CopiedFiles":0,"ForkedFiles":[]}]\'\n',
      );

      await expectLater(
        FlutterDesignUpdater(
          projectRoot: consumer.path,
          packageRoot: upstream.path,
        ).run(runPubGet: false),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('ownership baseline'),
              contains('-BaselineTemplateRoot'),
              contains('-BaselineReleaseTag'),
            ),
          ),
        ),
      );
    },
  );

  test('keeps a successful fork result and reports it to the consumer', () async {
    writeDeclaredPubspec(upstream.path);
    writePackageConfig(upstream.path);
    writeTemplateUpdater(
      'Write-Host "PRESERVE FORK lib/src/shared/widgets/app_page_header.dart"\n'
      'Write-Output \'[{"Project":"x","NeedsBaseline":false,"ForkedFiles":'
      '["lib/src/shared/widgets/app_page_header.dart"]}]\'\n',
    );

    final result = await FlutterDesignUpdater(
      projectRoot: consumer.path,
      packageRoot: upstream.path,
    ).run(runPubGet: false);

    expect(result.dependencyState, 'current');
    expect(result.templateProjects, 1);
    expect(result.templateForks, <String>[
      'lib/src/shared/widgets/app_page_header.dart',
    ]);
  });

  test('reports pubspec dependency and asset forks from the updater', () async {
    writeDeclaredPubspec(upstream.path);
    writePackageConfig(upstream.path);
    writeTemplateUpdater(
      'Write-Output \'[{"Project":"x","NeedsBaseline":false,"ForkedFiles":'
      '["lib/src/shared/widgets/app_page_header.dart"],'
      '"DependencyOverrides":["liquid_glass_widgets"],'
      '"AssetOverrides":["components/component_requirements.json"]}]\'\n',
    );

    final result = await FlutterDesignUpdater(
      projectRoot: consumer.path,
      packageRoot: upstream.path,
    ).run(runPubGet: false);

    expect(result.templateForks, <String>[
      'lib/src/shared/widgets/app_page_header.dart',
      'pubspec dependency: liquid_glass_widgets',
      'pubspec asset: components/component_requirements.json',
    ]);
    expect(result.toJson()['templateForks'], result.templateForks);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('package mirrors and standard template stay byte-identical', () {
    final mirrorPairs = <(String, String)>[];
    for (final directory in <String>[
      'motion',
      'package',
      'theme',
      'shared/widgets',
      'shared/platform',
    ]) {
      final runtimeDir = Directory('lib/src/$directory');
      for (final entity in runtimeDir.listSync()) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final name = entity.uri.pathSegments.last;
        if (directory == 'shared/platform' &&
            name == 'showcase_demo_file_platform.dart') {
          continue;
        }
        final relative = entity.path
            .replaceAll('\\', '/')
            .substring('lib/src/'.length);
        mirrorPairs.add((
          entity.path,
          'skill-package/flutter-app-design/assets/$relative',
        ));
      }
    }
    for (final name in <String>[
      'app_escape_dispatcher.dart',
      'window_chrome.dart',
      'windows_app_shell.dart',
    ]) {
      mirrorPairs.add((
        'lib/src/shared/$name',
        'skill-package/flutter-app-design/assets/shared/$name',
      ));
    }

    expect(mirrorPairs, isNotEmpty);
    for (final pair in mirrorPairs) {
      final runtime = File(pair.$1);
      final asset = File(pair.$2);
      expect(asset.existsSync(), isTrue, reason: 'missing mirror ${pair.$2}');
      expect(
        asset.readAsBytesSync(),
        runtime.readAsBytesSync(),
        reason: 'stale mirror ${pair.$2}',
      );
    }

    for (final legacy in <String>[
      'skill-package/flutter-app-design/assets/widgets',
      'skill-package/flutter-app-design/assets/platform',
      'skill-package/flutter-app-design/assets/app_ui_tokens.dart',
      'skill-package/flutter-app-design/assets/app_dynamic_island_message_platform.dart',
    ]) {
      expect(
        FileSystemEntity.typeSync(legacy),
        FileSystemEntityType.notFound,
        reason: 'legacy mirror must stay removed: $legacy',
      );
    }

    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\S+)\s*$',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    final componentIndexFile = File(
      'skill-package/flutter-app-design/component_index.json',
    );
    final componentIndex =
        jsonDecode(componentIndexFile.readAsStringSync())
            as Map<String, dynamic>;
    expect(componentIndex['version'], version);

    final components = componentIndex['app_owned_components'] as List<dynamic>;
    final names = <String>{};
    for (final raw in components) {
      final item = raw as Map<String, dynamic>;
      final name = item['name'] as String;
      final assetPath = item['asset'] as String;
      names.add(name);
      expect(
        File('skill-package/flutter-app-design/$assetPath').existsSync(),
        isTrue,
        reason: '$name points to missing $assetPath',
      );
    }
    expect(
      names,
      containsAll(<String>[
        'WindowChrome',
        'AppWindowsShell',
        'WindowsBackdropMaterial',
        'AppResponsiveGrid',
        'AppTabbedWorkspaceController',
        'AppMasterDetailPageRoute',
        'AppVerticalSplitRatioHandle',
      ]),
    );

    final manifestFile = File(
      'skill-package/flutter-app-design/standard_template_manifest.json',
    );
    final manifest =
        jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    final entries = manifest['files'] as List<dynamic>;
    final nativeTargets = <String>{};

    for (final raw in entries) {
      final entry = raw as Map<String, dynamic>;
      final source = File(
        'skill-package/flutter-app-design/${entry['source'] as String}',
      );
      final targetPath = entry['target'] as String;
      expect(
        source.existsSync(),
        isTrue,
        reason: 'missing manifest source ${source.path}',
      );

      if (targetPath.startsWith('lib/src/')) {
        final runtime = File(targetPath);
        expect(runtime.existsSync(), isTrue, reason: 'missing $targetPath');
        expect(
          source.readAsBytesSync(),
          runtime.readAsBytesSync(),
          reason: 'manifest source drift for $targetPath',
        );
      } else if (targetPath.startsWith('windows/runner/')) {
        nativeTargets.add(targetPath);
        final runtime = File(targetPath);
        expect(runtime.existsSync(), isTrue, reason: 'missing $targetPath');
        expect(
          source.readAsBytesSync(),
          runtime.readAsBytesSync(),
          reason: 'native template drift for $targetPath',
        );
      }
    }

    expect(
      nativeTargets,
      containsAll(<String>[
        'windows/runner/CMakeLists.txt',
        'windows/runner/dynamic_island_message_bridge.cpp',
        'windows/runner/dynamic_island_message_bridge.h',
        'windows/runner/open_with_bridge.cpp',
        'windows/runner/open_with_bridge.h',
        'windows/runner/flutter_window.cpp',
        'windows/runner/flutter_window.h',
        'windows/runner/win32_window.cpp',
        'windows/runner/win32_window.h',
        'windows/runner/windows_shell_contract.h',
      ]),
    );

    final templateRoot = Directory(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter',
    );
    final ownership =
        jsonDecode(
              File(
                '${templateRoot.path}/.flutter-app-design-template-ownership.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    expect(ownership['templateVersion'], manifest['template']['version']);
    expect(ownership['sourceReleaseTag'], manifest['source']['releaseTag']);
    for (final entry in entries) {
      final item = entry as Map<String, dynamic>;
      final target = File('${templateRoot.path}/${item['target'] as String}');
      expect(
        target.existsSync(),
        isTrue,
        reason: 'template missing ${target.path}',
      );
      final source = File(
        'skill-package/flutter-app-design/${item['source'] as String}',
      );
      final ownedFile = ownership['files'][item['target']];
      expect(ownedFile['state'], 'owned');
      expect(base64Decode(ownedFile['content']), source.readAsBytesSync());
      expect(
        target.readAsBytesSync(),
        source.readAsBytesSync(),
        reason: 'template target drift ${item['target']}',
      );
    }

    expect(
      File(
        '${templateRoot.path}/standard_template_manifest.json',
      ).readAsBytesSync(),
      manifestFile.readAsBytesSync(),
    );
    expect(
      File(
        '${templateRoot.path}/skill-package/flutter-app-design/component_index.json',
      ).readAsBytesSync(),
      componentIndexFile.readAsBytesSync(),
    );

    for (final forbidden in <String>[
      '.dart_tool',
      'build',
      '.flutter-plugins-dependencies',
      'android/local.properties',
    ]) {
      expect(
        FileSystemEntity.typeSync('${templateRoot.path}/$forbidden'),
        FileSystemEntityType.notFound,
        reason: 'template must not contain generated cache $forbidden',
      );
    }
  });

  test(
    'release package keeps reusable templates and excludes local artifacts',
    () {
      final packageScript = File(
        'command/Test-FlutterPackage.ps1',
      ).readAsStringSync();
      expect(
        packageScript,
        contains("@('assets', 'references', 'scripts', 'templates', 'tools')"),
      );

      final pubignore = File('.pubignore').readAsStringSync();
      for (final entry in <String>[
        '/%SystemDrive%/',
        '/graphflow-out/',
        '/build-debug*.log',
        '/tools/',
      ]) {
        expect(pubignore, contains(entry), reason: 'missing pub ignore $entry');
      }

      final templateZip = File(
        'skill-package/flutter-app-design/templates/initialized_blank_flutter.zip',
      );
      expect(templateZip.existsSync(), isTrue);
      expect(templateZip.lengthSync(), greaterThan(0));
    },
  );
}

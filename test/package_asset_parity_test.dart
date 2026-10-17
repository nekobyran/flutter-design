import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

List<String> zipEntryNames(List<int> bytes) {
  int u16(int offset) => bytes[offset] | (bytes[offset + 1] << 8);
  int u32(int offset) =>
      bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);

  var endOfDirectory = -1;
  for (var offset = bytes.length - 22; offset >= 0; offset--) {
    if (u32(offset) == 0x06054b50) {
      endOfDirectory = offset;
      break;
    }
  }
  if (endOfDirectory < 0) {
    throw StateError('archive has no end-of-central-directory record');
  }

  final total = u16(endOfDirectory + 10);
  var cursor = u32(endOfDirectory + 16);
  final names = <String>[];
  for (var index = 0; index < total; index++) {
    if (u32(cursor) != 0x02014b50) {
      throw StateError('archive central directory is malformed');
    }
    final nameLength = u16(cursor + 28);
    names.add(
      utf8.decode(bytes.sublist(cursor + 46, cursor + 46 + nameLength)),
    );
    cursor += 46 + nameLength + u16(cursor + 30) + u16(cursor + 32);
  }
  return names;
}

const Set<String> generatedTemplateSegments = <String>{
  '.dart_tool',
  '.cache',
  'build',
  'ephemeral',
  '.plugin_symlinks',
};

bool isGeneratedTemplatePath(String slashSeparatedPath) =>
    slashSeparatedPath.split('/').any(generatedTemplateSegments.contains);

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
      'web_viewport_scope.dart',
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
    final pluginTargets = <String>{};

    const templateRootPath =
        'skill-package/flutter-app-design/templates/initialized_blank_flutter';
    const pluginRootPath = 'plugin/flutter_design_windows';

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
      } else if (targetPath.startsWith('$pluginRootPath/')) {
        // The nested Windows plugin ships from three byte-identical copies: the
        // path dependency the package resolves, the canonical asset mirror, and
        // the initialized template.
        pluginTargets.add(targetPath);
        for (final mirror in <String>[
          targetPath,
          '$templateRootPath/$targetPath',
        ]) {
          final copy = File(mirror);
          expect(copy.existsSync(), isTrue, reason: 'missing plugin $mirror');
          expect(
            copy.readAsBytesSync(),
            source.readAsBytesSync(),
            reason: 'plugin mirror drift for $mirror',
          );
        }
      }
    }

    // The runner mirror publishes the stock Flutter host files only; every
    // native bridge and the shell contract are owned by the plugin now.
    expect(
      nativeTargets,
      equals(<String>{
        'windows/runner/CMakeLists.txt',
        'windows/runner/flutter_window.cpp',
        'windows/runner/flutter_window.h',
        'windows/runner/win32_window.cpp',
        'windows/runner/win32_window.h',
      }),
      reason: 'the runner mirror must publish the stock host only',
    );

    expect(
      pluginTargets,
      equals(<String>{
        'plugin/flutter_design_windows/pubspec.yaml',
        'plugin/flutter_design_windows/windows/CMakeLists.txt',
        'plugin/flutter_design_windows/windows/dynamic_island_message_bridge.cpp',
        'plugin/flutter_design_windows/windows/dynamic_island_message_bridge.h',
        'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp',
        'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.h',
        'plugin/flutter_design_windows/windows/flutter_design_windows_plugin_c_api.cpp',
        'plugin/flutter_design_windows/windows/include/'
            'flutter_design_windows/flutter_design_windows_plugin_c_api.h',
        'plugin/flutter_design_windows/windows/open_with_bridge.cpp',
        'plugin/flutter_design_windows/windows/open_with_bridge.h',
        'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
        'plugin/flutter_design_windows/windows/window_chrome_host.h',
        'plugin/flutter_design_windows/windows/windows_shell_contract.h',
      }),
      reason: 'the plugin must publish its complete native source set',
    );

    for (final name in <String>[
      'dynamic_island_message_bridge.cpp',
      'dynamic_island_message_bridge.h',
      'open_with_bridge.cpp',
      'open_with_bridge.h',
      'windows_shell_contract.h',
    ]) {
      for (final mirror in <String>[
        'skill-package/flutter-app-design/assets/windows/runner/$name',
        '$templateRootPath/windows/runner/$name',
        'windows/runner/$name',
      ]) {
        expect(
          File(mirror).existsSync(),
          isFalse,
          reason: 'legacy runner bridge $mirror must stay removed',
        );
      }
    }

    // Strong stock5 runner check across root, canonical assets, and template.
    for (final runnerPath in <String>[
      'windows/runner',
      'skill-package/flutter-app-design/assets/windows/runner',
      '$templateRootPath/windows/runner',
    ]) {
      final win32Window = File(
        '$runnerPath/win32_window.cpp',
      ).readAsStringSync();
      expect(win32Window, contains('WS_OVERLAPPEDWINDOW'));
      expect(
        win32Window,
        contains('window_class.style = CS_HREDRAW | CS_VREDRAW;'),
      );
      for (final token in <String>[
        'kCustomFrameWindowStyle',
        'windows_shell_contract.h',
        'WM_NCUAHDRAWCAPTION',
        'WM_NCUAHDRAWFRAME',
        'SetWindowSubclass',
        'DynamicIslandMessageBridge',
        'OpenWithBridge',
      ]) {
        expect(
          win32Window,
          isNot(contains(token)),
          reason:
              '$runnerPath/win32_window.cpp must not carry plugin owner $token',
        );
      }

      final flutterWindow = File(
        '$runnerPath/flutter_window.cpp',
      ).readAsStringSync();
      expect(
        flutterWindow,
        contains('RegisterPlugins(flutter_controller_->engine());'),
      );
      for (final token in <String>[
        'DynamicIslandMessageBridge',
        'OpenWithBridge',
        'SetSystemBackdropEnabled',
        'windows_shell_contract.h',
      ]) {
        expect(
          flutterWindow,
          isNot(contains(token)),
          reason:
              '$runnerPath/flutter_window.cpp must not carry plugin token $token',
        );
      }

      final cmake = File('$runnerPath/CMakeLists.txt').readAsStringSync();
      for (final token in <String>[
        'dynamic_island_message_bridge',
        'open_with_bridge',
        'windows_shell_contract',
      ]) {
        expect(
          cmake,
          isNot(contains(token)),
          reason:
              '$runnerPath/CMakeLists.txt must not reference legacy bridge $token',
        );
      }

      final flutterWindowH = File(
        '$runnerPath/flutter_window.h',
      ).readAsStringSync();
      final win32WindowH = File(
        '$runnerPath/win32_window.h',
      ).readAsStringSync();
      for (final token in <String>[
        'dynamic_island_message_bridge.h',
        'open_with_bridge.h',
        'windows_shell_contract.h',
      ]) {
        expect(flutterWindowH, isNot(contains(token)));
        expect(win32WindowH, isNot(contains(token)));
      }
    }

    // Canonical plugin contract check across root, assets mirror, and template.
    for (final pluginPath in <String>[
      pluginRootPath,
      'skill-package/flutter-app-design/assets/$pluginRootPath',
      '$templateRootPath/$pluginRootPath',
    ]) {
      final pluginPubspec = File('$pluginPath/pubspec.yaml').readAsStringSync();
      expect(
        pluginPubspec,
        contains('pluginClass: FlutterDesignWindowsPluginCApi'),
        reason: '$pluginPath/pubspec.yaml must declare the plugin class',
      );
      final pluginCmake = File(
        '$pluginPath/windows/CMakeLists.txt',
      ).readAsStringSync();
      expect(
        pluginCmake,
        contains('flutter_design_windows'),
        reason: '$pluginPath CMake must define flutter_design_windows',
      );
      final chromeHost = File(
        '$pluginPath/windows/window_chrome_host.cpp',
      ).readAsStringSync();
      expect(chromeHost, contains('SetWindowSubclass('));
      expect(chromeHost, contains('windows_shell::kTitleBarLogicalHeight'));
      expect(chromeHost, contains('SetWindowCompositionAttribute'));
      final shellContract = File(
        '$pluginPath/windows/windows_shell_contract.h',
      ).readAsStringSync();
      expect(shellContract, contains('kTitleBarLogicalHeight'));
      expect(shellContract, contains('kBackdropChannel'));
      final openWith = File(
        '$pluginPath/windows/open_with_bridge.cpp',
      ).readAsStringSync();
      expect(openWith, contains('Utf8FromUtf16'));
      final pluginEntry = File(
        '$pluginPath/windows/flutter_design_windows_plugin.cpp',
      ).readAsStringSync();
      expect(pluginEntry, contains('RegisterTopLevelWindowProcDelegate'));
      expect(pluginEntry, contains('DynamicIslandMessageBridge'));
      expect(pluginEntry, contains('OpenWithBridge'));
    }

    final dependencies =
        manifest['pubspecDependencies'] as Map<String, dynamic>;
    expect(
      dependencies['flutter_design_windows'],
      '{path: plugin/flutter_design_windows}',
      reason: 'the manifest must publish the plugin as a path dependency',
    );
    expect(
      pubspec,
      contains('flutter_design_windows:'),
      reason: 'root pubspec must declare the nested Windows plugin',
    );
    expect(
      pubspec,
      contains('path: plugin/flutter_design_windows'),
      reason: 'root pubspec must declare the plugin as a path dependency',
    );
    final templatePubspec = File(
      '$templateRootPath/pubspec.yaml',
    ).readAsStringSync();
    expect(templatePubspec, contains('flutter_design_windows:'));
    expect(templatePubspec, contains('path: plugin/flutter_design_windows'));

    final templateRoot = Directory(templateRootPath);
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
      for (final staged in <String>[
        "@('assets', 'references', 'scripts', 'tools')",
        'command/Update-FlutterDesign.ps1',
        'command/Update-FlutterDesign.cmd',
        'command/FlutterDesign.ActiveSource.ps1',
        'templates/initialized_blank_flutter.zip',
      ]) {
        expect(
          packageScript,
          contains(staged),
          reason: 'package script must stage $staged',
        );
      }

      final pubignore = File('.pubignore').readAsStringSync();
      for (final entry in <String>[
        '/%SystemDrive%/',
        '/graphflow-out/',
        '/build-debug*.log',
        '/tools/',
      ]) {
        expect(pubignore, contains(entry), reason: 'missing pub ignore $entry');
      }

      const templateRoot =
          'skill-package/flutter-app-design/templates/initialized_blank_flutter';
      final templateZip = File('$templateRoot.zip');
      expect(templateZip.existsSync(), isTrue);
      expect(templateZip.lengthSync(), greaterThan(0));

      // The canonical archive is the shipping source for the template folder,
      // so it must carry exactly the real template files and no SDK cache.
      final archived = zipEntryNames(templateZip.readAsBytesSync());
      expect(archived, isNotEmpty);
      for (final name in archived) {
        expect(
          isGeneratedTemplatePath(name),
          isFalse,
          reason: 'canonical template archive ships generated SDK cache $name',
        );
      }
      final expected = <String>{};
      for (final entity in Directory(
        templateRoot,
      ).listSync(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final relative = entity.path
            .replaceAll('\\', '/')
            .substring(templateRoot.length + 1);
        if (isGeneratedTemplatePath(relative) ||
            relative == 'android/local.properties' ||
            relative.endsWith('/.flutter-plugins-dependencies')) {
          continue;
        }
        expected.add(relative);
      }
      expect(
        archived.toSet(),
        expected,
        reason: 'canonical template archive must mirror the template folder',
      );
    },
  );
}

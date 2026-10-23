import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/flutter_design_component_query.dart';
import 'package:flutter_design/src/package/flutter_design_component_names.dart';

void main() {
  final provider = FlutterDesignComponentQuery(Directory.current.path);

  test(
    'batch Chinese and English names return the same public contracts',
    () async {
      final result = await provider.query(
        names: ['组合动效', 'AppResponsiveGrid', '组合动效', '无缝卡片'],
      );
      expect(result['mode'], 'query');
      final components = (result['components'] as List).cast<Map>();
      expect(components.map((item) => item['englishName']), [
        'AppMotionEffects',
        'AppResponsiveGrid',
        'AppSeamlessCard',
      ]);
      for (final item in components) {
        expect(
          item['chineseName'],
          flutterDesignChineseNames[item['englishName']],
        );
        expect(
          item['publicImport'],
          'package:flutter_design/flutter_design.dart',
        );
        expect(item['usage'], isNotEmpty);
        expect(item['requirements'], isNotEmpty);
        expect(File(item['sourcePath'] as String).existsSync(), isTrue);
      }
      expect(
        jsonEncode(components.last['requirements']),
        contains('禁止业务手写 Hero'),
      );
      expect(result['basicSkillText'], contains('Batch Chinese/English names'));
    },
  );

  test(
    'list includes bilingual core and standard entries without loading recipes',
    () async {
      final result = await provider.query();
      expect(result['mode'], 'list');
      final components = (result['components'] as List).cast<Map>();
      expect(result['componentCount'], components.length);
      expect(
        components.map((item) => item['name']),
        containsAll([
          'FlutterDesignShowcaseApp',
          'runFlutterDesignShowcase',
          'Switch',
          'AppWebPage',
          'AppWebPageController',
          'AppWorkspaceTabBar',
        ]),
      );
      for (final item in components) {
        expect(item['chineseName'], isNotEmpty);
        expect(item['englishName'], isNotEmpty);
        expect(
          item['chineseName'],
          flutterDesignChineseNames[item['englishName']],
        );
        expect(item.containsKey('requirements'), isFalse);
      }
    },
  );

  test('queries return only resolvable Flutter contracts', () async {
    final repositoryRoot = Directory.current.absolute.path;
    final result = await provider.query(
      names: ['AppMotionEffects', 'AppAdaptiveNavigationBar'],
    );
    final components = (result['components'] as List).cast<Map>();

    for (final component in components) {
      expect(jsonEncode(component).toLowerCase(), isNot(contains('kotlin')));
      final platforms = (component['platforms'] as Map).cast<String, dynamic>();
      expect(platforms.keys.toList(), ['flutter']);

      final flutter = platforms['flutter'] as Map;
      final sourcePath = flutter['sourcePath'] as String;
      final source = File(sourcePath);
      expect(source.absolute.path, startsWith(repositoryRoot));
      expect(source.existsSync(), isTrue);

      for (final path in (component['guidance'] as List).cast<String>()) {
        expect(path, startsWith('components/guidance/flutter/'));
        expect(File(path).existsSync(), isTrue);
      }

      final requirements = (flutter['requirements'] as List).cast<Map>();
      expect(requirements, isNotEmpty);
      for (final rule in requirements) {
        final ruleSource = rule['source'] as String;
        if (ruleSource == 'public-package-contract') continue;
        expect(ruleSource, startsWith('components/guidance/flutter/'));
        expect(File(ruleSource).existsSync(), isTrue);
      }
    }
  });

  test(
    'unknown batch member reports the name instead of silently dropping it',
    () async {
      await expectLater(
        provider.query(names: ['AppMotionEffects', 'MissingWidget']),
        throwsA(
          isA<ArgumentError>().having(
            (error) => error.message.toString(),
            'message',
            contains('MissingWidget'),
          ),
        ),
      );
    },
  );

  test('component-specific recipes live outside the Skill', () {
    final root = File(
      'skill-package/flutter-app-design/SKILL.md',
    ).readAsStringSync();
    expect(root, contains('flutter_design.components'));
    expect(root, contains('flutter_design:flutter_design_components'));
    final references = Directory('skill-package/flutter-app-design/references');
    for (final file in references.listSync().whereType<File>()) {
      if (!file.path.endsWith('.md')) continue;
      expect(
        file.readAsStringSync(),
        isNot(matches(r'\bApp[A-Z]\w*\b')),
        reason: 'component use remains in ${file.path}',
      );
    }
    final requirements = File(
      'components/component_requirements.json',
    ).readAsStringSync();
    expect(requirements, contains('AppWindowsShell'));
    expect(requirements, contains('AppSettingsPage'));
    expect(requirements, contains('AppMotionEffects'));
    expect(requirements, contains('AppWebPage'));
    expect(requirements, contains('AppWebPageController'));
    expect(requirements, contains('AppWorkspaceTabBar'));
    expect(requirements, contains('web/embedded-page'));
    expect(requirements, contains('desktop/density'));
  });

  test(
    'queries resolve embedded web component contracts and requirements',
    () async {
      final result = await provider.query(
        names: ['标准内置Web页面', 'AppWebPageController', '工作区标签栏'],
      );
      expect(result['mode'], 'query');
      final components = (result['components'] as List).cast<Map>();
      expect(components.map((item) => item['englishName']), [
        'AppWebPage',
        'AppWebPageController',
        'AppWorkspaceTabBar',
      ]);
      for (final item in components) {
        expect(
          item['chineseName'],
          flutterDesignChineseNames[item['englishName']],
        );
        expect(
          item['publicImport'],
          'package:flutter_design/flutter_design.dart',
        );
        expect(item['usage'], isNotEmpty);
        final requirements = (item['requirements'] as List).cast<Map>();
        expect(requirements, isNotEmpty);
        expect(
          requirements.any((rule) => rule['section'] == 'web/embedded-page'),
          isTrue,
        );
      }
      final webPage = components.first;
      final webRule = (webPage['requirements'] as List).cast<Map>().firstWhere(
        (rule) => rule['section'] == 'web/embedded-page',
      );
      expect(webRule['text'], contains('flutter_inappwebview 6.1.5'));
      expect(webRule['text'], contains('AppWebPage'));
    },
  );

  test(
    'queries resolve desktop density contract for theme and scale',
    () async {
      final result = await provider.query(names: ['AppTheme', 'AppTextScale']);
      final components = (result['components'] as List).cast<Map>();
      for (final component in components) {
        final requirements = (component['requirements'] as List).cast<Map>();
        expect(
          requirements.any((rule) => rule['section'] == 'desktop/density'),
          isTrue,
        );
      }
      final themeRule = (components.first['requirements'] as List)
          .cast<Map>()
          .firstWhere((rule) => rule['section'] == 'desktop/density');
      expect(themeRule['text'], contains('AppPlatformProfile'));
      expect(themeRule['text'], contains('AppTheme.create'));
    },
  );
}

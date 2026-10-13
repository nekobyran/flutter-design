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

  test('Kotlin motion contract excludes Flutter desktop policies', () async {
    final result = await provider.query(names: ['AppMotionEffects']);
    final component = (result['components'] as List).single as Map;
    final kotlin = (component['platforms'] as Map)['kotlin'] as Map;
    expect(kotlin['sourcePath'], endsWith('AppMotionEffects.kt'));
    for (final raw in kotlin['requirements'] as List) {
      final rule = raw as Map;
      expect(rule['source'], isNot(contains('guidance/flutter/')));
      expect(rule['section'], isNot('desktop/page-forms'));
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
  });
}

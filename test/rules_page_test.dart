import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/rules/rules_page.dart';
import 'package:flutter_design/src/shared/platform/app_rules_export.dart';
import 'package:flutter_design/src/shared/platform/app_rules_override_storage.dart';
import 'package:flutter_design/src/shared/rules/app_rules_catalog.dart';
import 'package:flutter_design/src/shared/rules/app_rules_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('规则目录包含全部组件与插件，规则 ID 唯一且共享规则只出现一次', () async {
    final catalog = await AppRulesCatalog.load(rootBundle);
    final index =
        jsonDecode(await rootBundle.loadString(appComponentIndexAsset))
            as Map<String, dynamic>;
    final indexedNames = <String>{
      for (final key in ['app_owned_components', 'standard_components'])
        for (final component in index[key] as List)
          (component as Map<String, dynamic>)['name'] as String,
    };

    final components = catalog.subjects.where(
      (subject) => subject.kind == AppRuleSubjectKind.component,
    );
    final plugins = catalog.subjects.where(
      (subject) => subject.kind == AppRuleSubjectKind.plugin,
    );
    expect(components.length, indexedNames.length);
    expect(
      components.map((subject) => subject.id).toSet(),
      containsAll(indexedNames.map((name) => 'component/$name')),
    );
    expect(plugins.length, greaterThanOrEqualTo(10));
    expect(
      catalog.rules.map((rule) => rule.id).toSet().length,
      catalog.rules.length,
    );

    final editor = catalog.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    expect(editor.chineseName, '文本编辑器');
    expect(editor.requirementIds, isNotEmpty);
    final usageRule = catalog.ruleById(editor.usageRuleId)!;
    expect(usageRule.source, appComponentRequirementsAsset);
    expect(usageRule.pointer, 'components.AppTextEditor.usage');
    expect(usageRule.text, editor.usage);
    final sharedRuleId = editor.requirementIds.firstWhere(
      (id) => !id.endsWith(':usage'),
    );
    final sharedRule = catalog.ruleById(sharedRuleId)!;
    expect(sharedRule.appliesTo.length, greaterThan(1));
    expect(catalog.rules.where((rule) => rule.id == sharedRule.id).length, 1);
    final windowsPlugin = catalog.subjects.singleWhere(
      (subject) => subject.id == 'plugin/flutter_design_windows',
    );
    expect(windowsPlugin.version, '1.5.1');
    expect(
      windowsPlugin.requirementIds,
      contains('plugin/flutter_design_windows:usage'),
    );
    expect(
      catalog.ruleById('plugin/flutter_design_windows:usage')!.pointer,
      'plugins.flutter_design_windows.usage',
    );
    for (final subject in catalog.subjects) {
      expect(subject.chineseName, isNotEmpty);
      expect(subject.englishName, isNotEmpty);
      expect(subject.version, isNotEmpty);
      for (final ruleId in subject.requirementIds) {
        expect(
          catalog.ruleById(ruleId),
          isNotNull,
          reason: '${subject.id} 引用了不存在的规则 $ruleId',
        );
      }
    }
  });

  test('编辑按唯一规则 ID 持久化，并在导出 bundle 中保留原文与编辑标记', () async {
    final storage = _MemoryRulesStorage();
    final first = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
      clock: () => DateTime.utc(2026, 10, 24, 12),
    );
    await first.load();
    final editor = first.catalog!.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    first.selectSubject(editor.id);
    final rule = first.selectedRules.first;
    first.selectRule(rule.id);
    first.updateDraft('${rule.originalText}\n用户补充要求');
    await first.saveDraft();

    final second = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
      clock: () => DateTime.utc(2026, 10, 24, 12),
    );
    await second.load();
    final restored = second.catalog!.ruleById(rule.id)!;
    expect(restored.edited, isTrue);
    expect(restored.text, '${rule.originalText}\n用户补充要求');
    expect(restored.originalText, rule.originalText);
    final sharingSubject = second.catalog!.subjects.firstWhere(
      (subject) =>
          subject.id != editor.id && subject.requirementIds.contains(rule.id),
    );
    final sharedCopy = second.catalog!
        .rulesFor(sharingSubject)
        .singleWhere((item) => item.id == rule.id);
    expect(sharedCopy.text, restored.text);

    second.selectSubject(editor.id);
    second.selectRule(editor.usageRuleId);
    second.updateDraft('编辑后的组件用途说明');
    await second.saveDraft();
    final usagePersisted = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
    );
    await usagePersisted.load();
    final usageSubject = usagePersisted.catalog!.subjectById(editor.id)!;
    expect(usageSubject.usage, '编辑后的组件用途说明');
    expect(
      usagePersisted.catalog!.ruleById(editor.usageRuleId)!.edited,
      isTrue,
    );

    final exporter = _RecordingRulesExporter();
    final exporterController = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: exporter,
      clock: () => DateTime.utc(2026, 10, 24, 12, 34, 56),
    );
    await exporterController.load();
    await exporterController.exportAll();

    final bundle = jsonDecode(exporter.contents!) as Map<String, dynamic>;
    expect(bundle['kind'], 'flutter_design.rules.bundle');
    expect(exporter.fileName, contains('1.5.7+4051'));
    final subjects = (bundle['subjects'] as List).cast<Map<String, dynamic>>();
    final rules = (bundle['rules'] as List).cast<Map<String, dynamic>>();
    expect(subjects.length, greaterThanOrEqualTo(109));
    expect(rules.map((item) => item['id']).toSet().length, rules.length);
    final exportedRule = rules.singleWhere((item) => item['id'] == rule.id);
    expect(exportedRule['edited'], isTrue);
    expect(exportedRule['originalText'], rule.originalText);
    expect(exportedRule['text'], '${rule.originalText}\n用户补充要求');
    expect((exportedRule['appliesTo'] as List), isNotEmpty);
    expect(
      subjects.every(
        (item) =>
            (item['chineseName'] as String).isNotEmpty &&
            (item['englishName'] as String).isNotEmpty &&
            (item['version'] as String).isNotEmpty,
      ),
      isTrue,
    );
  });

  test('保存失败后切换到另一条规则，失败规则不会漏进存储', () async {
    final storage = _FailOnceRulesStorage();
    final controller = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
      clock: () => DateTime.utc(2026, 10, 24, 12),
    );
    await controller.load();
    final editor = controller.catalog!.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    controller.selectSubject(editor.id);
    final firstRule = controller.selectedRule!;
    final secondRule = controller.selectedRules.firstWhere(
      (rule) => rule.id != firstRule.id,
    );

    controller.updateDraft('${firstRule.originalText}\n第一次保存失败');
    await expectLater(controller.saveDraft(), throwsA(isA<StateError>()));
    expect(controller.catalog!.ruleById(firstRule.id)!.edited, isFalse);
    expect(storage.values, isNot(contains(firstRule.id)));

    controller.selectRule(secondRule.id);
    controller.updateDraft('${secondRule.originalText}\n第二次保存成功');
    await controller.saveDraft();

    expect(storage.values.keys, contains(secondRule.id));
    expect(storage.values.keys, isNot(contains(firstRule.id)));
    final reloaded = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
    );
    await reloaded.load();
    expect(reloaded.catalog!.ruleById(firstRule.id)!.edited, isFalse);
    expect(
      reloaded.catalog!.ruleById(secondRule.id)!.text,
      '${secondRule.originalText}\n第二次保存成功',
    );
  });

  test('重置保存失败后，后续保存保留原有 override', () async {
    final storage = _FailOnceRulesStorage();
    final controller = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: _RecordingRulesExporter(),
      clock: () => DateTime.utc(2026, 10, 24, 12),
    );
    await controller.load();
    final editor = controller.catalog!.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    controller.selectSubject(editor.id);
    final firstRule = controller.selectedRule!;
    final secondRule = controller.selectedRules.firstWhere(
      (rule) => rule.id != firstRule.id,
    );
    const savedText = '已保存的旧规则编辑';
    storage.values = <String, AppRuleOverride>{
      firstRule.id: AppRuleOverride(
        text: savedText,
        updatedAt: DateTime.utc(2026, 10, 24, 11),
      ),
    };
    await controller.load();
    controller.selectSubject(editor.id);
    expect(controller.catalog!.ruleById(firstRule.id)!.edited, isTrue);

    controller.selectRule(firstRule.id);
    await expectLater(
      controller.resetSelectedRule(),
      throwsA(isA<StateError>()),
    );
    expect(storage.values[firstRule.id]?.text, savedText);
    expect(controller.catalog!.ruleById(firstRule.id)!.edited, isTrue);

    controller.selectRule(secondRule.id);
    controller.updateDraft('${secondRule.originalText}\n另一条规则保存');
    await controller.saveDraft();

    expect(storage.values[firstRule.id]?.text, savedText);
    expect(
      storage.values[secondRule.id]?.text,
      '${secondRule.originalText}\n另一条规则保存',
    );
  });

  testWidgets('规则页可搜索、选择组件并保存编辑，导出按钮生成单文件', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = _MemoryRulesStorage();
    final exporter = _RecordingRulesExporter();
    final controller = AppRulesController(
      bundle: rootBundle,
      storage: storage,
      exporter: exporter,
      clock: () => DateTime.utc(2026, 10, 24, 12),
    );
    await tester.runAsync(controller.load);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RulesPage(controller: controller)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    await tester.enterText(
      find.byKey(const ValueKey('rules-search-field')),
      '文本编辑器',
    );
    await tester.pump(const Duration(milliseconds: 300));
    final subject = find.byKey(
      const ValueKey('rule-subject-component/AppTextEditor'),
    );
    expect(subject, findsOneWidget);
    await tester.tap(subject);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('rules-subject-title')), findsOneWidget);

    final field = find.byKey(const ValueKey('app-text-editor-field'));
    final save = find.byKey(const ValueKey('app-text-editor-save'));
    await tester.ensureVisible(field);
    expect(tester.widget<IconButton>(save).onPressed, isNull);
    await tester.enterText(field, '界面保存的编辑内容');
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IconButton>(save).onPressed, isNotNull);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 300));
    expect(storage.values, isNotEmpty);
    expect(storage.values.values.single.text, '界面保存的编辑内容');
    expect(tester.widget<IconButton>(save).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('rules-search-field')),
      '',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(field, '未保存的草稿');
    await tester.pump(const Duration(milliseconds: 300));
    final otherSubject = controller.catalog!.subjects.firstWhere(
      (item) => item.id != controller.selectedSubject!.id,
    );
    await tester.tap(find.byKey(ValueKey('rule-subject-${otherSubject.id}')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('rules-draft-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rules-draft-discard')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(storage.values.values.single.text, '界面保存的编辑内容');

    await tester.tap(find.byKey(const ValueKey('rules-export-all')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(exporter.contents, isNotNull);
    expect(exporter.fileName, endsWith('.json'));
  });

  testWidgets('宽窄断点切换保留同一详情与未保存草稿', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppRulesController(
      bundle: rootBundle,
      storage: _MemoryRulesStorage(),
      exporter: _RecordingRulesExporter(),
    );
    await tester.runAsync(controller.load);
    final editor = controller.catalog!.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    controller.selectSubject(editor.id);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RulesPage(controller: controller)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    final field = find.byKey(const ValueKey('app-text-editor-field'));
    await tester.ensureVisible(field);
    await tester.enterText(field, '断点切换前草稿');
    await tester.pump(const Duration(milliseconds: 300));

    tester.view.physicalSize = const Size(700, 900);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('rules-subject-title')), findsOneWidget);
    final textField = tester.widget<TextField>(field);
    expect(textField.controller!.text, '断点切换前草稿');
    expect(controller.hasUnsavedChanges, isTrue);
  });

  testWidgets('导出前保存草稿失败时显示错误且不生成 bundle', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final exporter = _RecordingRulesExporter();
    final controller = AppRulesController(
      bundle: rootBundle,
      storage: _FailingRulesStorage(),
      exporter: exporter,
    );
    await tester.runAsync(controller.load);
    final editor = controller.catalog!.subjects.singleWhere(
      (subject) => subject.englishName == 'AppTextEditor',
    );
    controller.selectSubject(editor.id);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RulesPage(controller: controller)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    final field = find.byKey(const ValueKey('app-text-editor-field'));
    await tester.ensureVisible(field);
    await tester.enterText(field, '无法持久化的草稿');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey('rules-export-all')));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const ValueKey('rules-export-save-first')));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.byKey(const ValueKey('rules-save-error-dialog')),
      findsOneWidget,
    );
    expect(exporter.contents, isNull);

    await tester.tap(find.text('关闭'));
    await tester.pump(const Duration(milliseconds: 400));
  });
}

class _MemoryRulesStorage implements AppRulesOverrideStorage {
  Map<String, AppRuleOverride> values = <String, AppRuleOverride>{};

  @override
  Future<Map<String, AppRuleOverride>> load() async =>
      Map<String, AppRuleOverride>.from(values);

  @override
  Future<void> save(Map<String, AppRuleOverride> overrides) async {
    values = Map<String, AppRuleOverride>.from(overrides);
  }
}

class _FailOnceRulesStorage extends _MemoryRulesStorage {
  bool _failNextSave = true;

  @override
  Future<void> save(Map<String, AppRuleOverride> overrides) async {
    if (_failNextSave) {
      _failNextSave = false;
      throw StateError('模拟首次存储写入失败');
    }
    await super.save(overrides);
  }
}

class _RecordingRulesExporter implements AppRulesExporter {
  String? contents;
  String? fileName;

  @override
  Future<AppRulesExportResult> exportJson({
    required String fileName,
    required String contents,
  }) async {
    this.contents = contents;
    this.fileName = fileName;
    return AppRulesExportResult(
      destination: fileName,
      isBrowserDownload: false,
    );
  }
}

class _FailingRulesStorage implements AppRulesOverrideStorage {
  @override
  Future<Map<String, AppRuleOverride>> load() async =>
      <String, AppRuleOverride>{};

  @override
  Future<void> save(Map<String, AppRuleOverride> overrides) async {
    throw StateError('模拟存储写入失败');
  }
}

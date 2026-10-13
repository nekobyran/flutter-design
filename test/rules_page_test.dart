import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/rules/rules_page.dart';

void main() {
  testWidgets('规则页按顶部标签显示中文技能说明', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: RulesPage()));
    await tester.pumpAndSettle();

    final rootText = tester.widget<SelectableText>(
      find.byKey(const ValueKey('raw-rule-text-总则')),
    );
    expect(rootText.data, contains('name: flutter-app-design'));
    expect(rootText.data, contains('**优先级**'));
    expect(rootText.data, isNot(contains('**Priority**')));

    await tester.tap(find.text('控件'));
    await tester.pumpAndSettle();

    final controlsText = tester.widget<SelectableText>(
      find.byKey(const ValueKey('raw-rule-text-控件')),
    );
    expect(controlsText.data, contains('flutter_design.components'));
    expect(controlsText.data, isNot(contains('AppAdaptiveActionMenu')));
    expect(controlsText.data, contains('不维护组件用法'));

    await tester.tap(find.text('初始化'));
    await tester.pumpAndSettle();

    final initializationText = tester.widget<SelectableText>(
      find.byKey(const ValueKey('raw-rule-text-初始化')),
    );
    expect(initializationText.data, contains('# 初始化'));
    expect(initializationText.data, contains('Windows 结构初始化'));
    expect(initializationText.data, isNot(contains('# Initialization')));
    expect(initializationText.data, isNot(contains('720×560dp')));
    expect(initializationText.data, isNot(contains('1301×855dp')));
  });
}

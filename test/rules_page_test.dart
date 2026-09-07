import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/rules/rules_page.dart';

void main() {
  testWidgets('rules page shows canonical raw markdown by top tabs', (
    tester,
  ) async {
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

    await tester.tap(find.text('控件'));
    await tester.pumpAndSettle();

    final controlsText = tester.widget<SelectableText>(
      find.byKey(const ValueKey('raw-rule-text-控件')),
    );
    expect(controlsText.data, contains('## 控件使用规范'));
    expect(controlsText.data, contains('AppAdaptiveActionMenu'));
  });
}

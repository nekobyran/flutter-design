import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';

void main() {
  testWidgets('page-level controls use the full test route viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fullPageControls = controlCatalog
        .where(
          (definition) =>
              definition.presentation == ControlDemoPresentation.fullPage,
        )
        .toList(growable: false);
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-sidebar-master-detail'),
    );
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-master-detail'),
    );
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-adaptive-navigation'),
    );

    for (final definition in fullPageControls) {
      await tester.pumpWidget(
        MaterialApp(home: ControlTestPage(definition: definition)),
      );
      await tester.pumpAndSettle();

      final page = find.byKey(ValueKey('full-page-demo-${definition.id}'));
      expect(
        page,
        findsOneWidget,
        reason: '${definition.id} must own its route',
      );
      expect(
        tester.getSize(page),
        const Size(1200, 800),
        reason: '${definition.id} must use the full route viewport',
      );
      expect(tester.takeException(), isNull);
    }
  });
}

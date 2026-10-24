import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';

void main() {
  test(
    'Material Slider stays listed as disabled and replaced by AppSlider',
    () {
      final material = controlCatalog.singleWhere(
        (item) => item.id == 'slider',
      );
      expect(material.englishName, 'Slider');
      expect(material.enabled, isFalse);
      expect(material.replacedBy, 'AppSlider');

      final owned = controlCatalog.singleWhere(
        (item) => item.id == 'app-slider',
      );
      expect(owned.englishName, 'AppSlider');
      expect(owned.enabled, isTrue);
      expect(owned.owned, isTrue);
      expect(owned.title, '胶囊数值滑块');
    },
  );

  testWidgets('disabled Slider card exposes its replacement and stays closed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
    await tester.pumpAndSettle();

    final disabled = find.byKey(const ValueKey('control-card-slider'));
    await tester.scrollUntilVisible(
      disabled,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: disabled, matching: find.text('已禁用')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: disabled, matching: find.text('改用 AppSlider')),
      findsOneWidget,
    );
    await tester.tap(disabled);
    await tester.pumpAndSettle();
    expect(find.byType(ControlTestPage), findsNothing);

    final owned = find.byKey(const ValueKey('control-card-app-slider'));
    await tester.scrollUntilVisible(
      owned,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(owned);
    await tester.pumpAndSettle();
    expect(find.byType(ControlTestPage), findsOneWidget);
    expect(find.text('AppSlider'), findsWidgets);
    expect(find.text('胶囊数值滑块'), findsWidgets);
  });
}

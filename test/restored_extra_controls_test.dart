import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets(
    'owned content, modal and page components are reachable from controls',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
      await tester.pumpAndSettle();
      for (final id in [
        'app-anchored-dropdown',
        'app-material-dialog',
        'app-content-switcher',
      ]) {
        final card = find.byKey(ValueKey('control-card-$id'));
        await tester.scrollUntilVisible(
          card,
          350,
          scrollable: find.byType(Scrollable).first,
        );
        expect(card, findsOneWidget);
      }
    },
  );

  testWidgets(
    'desktop dropdown showcase opens and changes controlled selection',
    (tester) async {
      final definition = controlCatalog.singleWhere(
        (item) => item.id == 'app-anchored-dropdown',
      );
      await tester.pumpWidget(
        MaterialApp(home: ControlTestPage(definition: definition)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppAnchoredDropdown<String>), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('catalog-owned-dropdown-trigger')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('宽松'));
      await tester.pumpAndSettle();
      expect(find.text('当前选择：宽松'), findsOneWidget);
    },
  );

  test('canonical component identities remain unique', () {
    expect(
      controlCatalog.map((item) => item.id).toSet().length,
      controlCatalog.length,
    );
    expect(
      controlCatalog.where((item) => item.id == 'app-responsive-grid'),
      hasLength(1),
    );
  });
}

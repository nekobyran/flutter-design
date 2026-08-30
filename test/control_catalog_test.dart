import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_design/src/pages/rules/rules_page.dart';

void main() {
  Future<void> pumpCatalog(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
    await tester.pumpAndSettle();
  }

  testWidgets('control catalog uses two portrait columns', (tester) async {
    await pumpCatalog(tester, const Size(430, 900));

    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('control-catalog-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
  });

  testWidgets('control catalog uses four landscape columns', (tester) async {
    await pumpCatalog(tester, const Size(900, 430));

    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('control-catalog-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
  });

  testWidgets('owned control card is highlighted and opens its test page', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));

    final ownedCard = find.byKey(
      const ValueKey('control-card-app-action-menu'),
    );
    await tester.scrollUntilVisible(
      ownedCard,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: ownedCard,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );

    await tester.tap(ownedCard);
    await tester.pumpAndSettle();
    expect(find.byType(ControlTestPage), findsOneWidget);
    expect(find.text('AppAdaptiveActionMenu'), findsWidgets);
    expect(find.text('自有'), findsOneWidget);
  });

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

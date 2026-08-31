import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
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
    expect(controlCatalog.take(2).map((item) => item.id).toList(), [
      'app-master-detail',
      'app-sidebar-master-detail',
    ]);
    await pumpCatalog(tester, const Size(430, 900));

    expect(find.text('AppFilePicker'), findsOneWidget);
    expect(find.text('AppMoreWaysToOpen'), findsOneWidget);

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

  testWidgets('self-drawn file picker is listed as an owned control', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));

    final filePickerCard = find.byKey(
      const ValueKey('control-card-file-picker'),
    );
    await tester.scrollUntilVisible(
      filePickerCard,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(filePickerCard, findsOneWidget);
    expect(
      find.descendant(
        of: filePickerCard,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );

    await tester.tap(filePickerCard);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-file-picker-button')),
      findsOneWidget,
    );
    expect(find.textContaining('不调用系统文件选择器'), findsOneWidget);
    expect(find.text('自有'), findsOneWidget);
  });

  testWidgets('more ways to open is exposed as an owned custom chooser', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));
    final card = find.byKey(const ValueKey('control-card-app-more-ways-open'));
    await tester.scrollUntilVisible(
      card,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(card, findsOneWidget);
    expect(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );
  });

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

  testWidgets(
    'standard master-detail paints both pane surfaces from route top',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final definition = controlCatalog.singleWhere(
        (item) => item.kind == ControlDemoKind.adaptiveMasterDetail,
      );
      await tester.pumpWidget(
        MaterialApp(home: ControlTestPage(definition: definition)),
      );
      await tester.pumpAndSettle();

      final master = find.byKey(
        const ValueKey('standard-master-detail-master-pane'),
      );
      final detail = find.byKey(
        const ValueKey('standard-master-detail-detail-pane'),
      );
      expect(tester.getTopLeft(master).dy, 0);
      expect(tester.getTopLeft(detail).dy, 0);
      expect(tester.getSize(master).height, 800);
      expect(tester.getSize(detail).height, 800);
      expect(
        find.byKey(const ValueKey('standard-master-detail-top-rule')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sidebar master-detail paints both pane surfaces from route top',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final definition = controlCatalog.singleWhere(
        (item) => item.kind == ControlDemoKind.sidebarMasterDetail,
      );
      await tester.pumpWidget(
        MaterialApp(home: ControlTestPage(definition: definition)),
      );
      await tester.pumpAndSettle();

      final sidebar = find.byKey(const ValueKey('sidebar-master-detail-pane'));
      final detail = find.byKey(
        const ValueKey('sidebar-master-detail-detail-pane'),
      );
      expect(tester.getTopLeft(sidebar).dy, 0);
      expect(tester.getTopLeft(detail).dy, 0);
      expect(tester.getSize(sidebar).height, 800);
      expect(tester.getSize(detail).height, 800);
      expect(
        find.byKey(const ValueKey('sidebar-master-detail-menu')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('sidebar-master-detail-top-rule')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('sidebar master-detail keeps detail primary on compact screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final definition = controlCatalog.singleWhere(
      (item) => item.kind == ControlDemoKind.sidebarMasterDetail,
    );
    await tester.pumpWidget(
      MaterialApp(home: ControlTestPage(definition: definition)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('详细内容 · 工作区 1'), findsOneWidget);
    final menu = find.byKey(const ValueKey('sidebar-master-detail-menu'));
    expect(menu, findsOneWidget);
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    final overlay = find.byKey(
      const ValueKey('app-sidebar-master-detail-overlay'),
    );
    expect(tester.getTopLeft(overlay).dx, 0);
    expect(tester.getTopLeft(overlay).dy, 0);
    expect(tester.getSize(overlay).height, 800);
    expect(find.text('工作区 2'), findsOneWidget);

    await tester.tap(find.text('工作区 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.textContaining('详细内容 · 工作区 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

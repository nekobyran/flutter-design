import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart'
    show AppAcrylicMaterial, AppTheme;
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_design/src/shared/widgets/app_master_detail_pane_header.dart';

void main() {
  testWidgets(
    'standard master workspace reveals acrylic while detail stays opaque',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final theme = AppTheme.create(
        seedColor: Colors.blue,
        brightness: Brightness.dark,
        platform: TargetPlatform.windows,
        transparentWindow: true,
      );
      final definition = controlCatalog.singleWhere(
        (item) => item.kind == ControlDemoKind.adaptiveMasterDetail,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (_, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: ControlTestPage(definition: definition),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Material>(
              find.byKey(const ValueKey('standard-master-detail-master-pane')),
            )
            .color,
        Colors.transparent,
      );
      expect(
        tester
            .widget<Material>(
              find.byKey(const ValueKey('standard-master-detail-detail-pane')),
            )
            .color,
        theme.colorScheme.surface,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('both master-detail modes paint pane surfaces from route top', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final standard = controlCatalog.singleWhere(
      (item) => item.kind == ControlDemoKind.adaptiveMasterDetail,
    );
    // The catalog page is always pushed in the app, so the pane headers see a
    // pop-capable navigator. Mounting it as the first route would hide the
    // panes' implicit back affordance and skew the title geometry both panes
    // are required to share.
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigatorKey, home: const SizedBox.shrink()),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => ControlTestPage(definition: standard),
      ),
    );
    await tester.pumpAndSettle();

    final standardMaster = find.byKey(
      const ValueKey('standard-master-detail-master-pane'),
    );
    final standardDetail = find.byKey(
      const ValueKey('standard-master-detail-detail-pane'),
    );
    expect(tester.getTopLeft(standardMaster).dy, 0);
    expect(tester.getTopLeft(standardDetail).dy, 0);
    expect(tester.getSize(standardMaster).height, 800);
    expect(tester.getSize(standardDetail).height, 800);
    expect(find.byType(VerticalDivider), findsNothing);
    final standardMasterTitle = find.text('标准主从 · 主列表');
    final standardDetailTitle = find.text('标准主从 · 项目 1');
    final masterTitleInset =
        tester.getTopLeft(standardMasterTitle).dx -
        tester.getTopLeft(standardMaster).dx;
    final detailTitleInset =
        tester.getTopLeft(standardDetailTitle).dx -
        tester.getTopLeft(standardDetail).dx;
    expect(detailTitleInset, closeTo(masterTitleInset, 0.01));
    expect(
      find.byKey(const ValueKey('standard-master-detail-top-rule')),
      findsOneWidget,
    );

    final sidebar = controlCatalog.singleWhere(
      (item) => item.kind == ControlDemoKind.sidebarMasterDetail,
    );
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => ControlTestPage(definition: sidebar),
      ),
    );
    await tester.pumpAndSettle();

    final sidebarPane = find.byKey(
      const ValueKey('sidebar-master-detail-pane'),
    );
    final sidebarDetail = find.byKey(
      const ValueKey('sidebar-master-detail-detail-pane'),
    );
    expect(tester.getTopLeft(sidebarPane).dy, 0);
    expect(tester.getTopLeft(sidebarDetail).dy, 0);
    expect(tester.getSize(sidebarPane).height, 800);
    expect(tester.getSize(sidebarDetail).height, 800);
    expect(find.byType(VerticalDivider), findsNothing);
    final sidebarMasterTitle = find.text('侧边栏主从 · 列表');
    final sidebarDetailTitle = find.text('详细内容 · 工作区 1');
    final sidebarMasterTitleInset =
        tester.getTopLeft(sidebarMasterTitle).dx -
        tester.getTopLeft(sidebarPane).dx;
    final sidebarDetailTitleInset =
        tester.getTopLeft(sidebarDetailTitle).dx -
        tester.getTopLeft(sidebarDetail).dx;
    expect(sidebarDetailTitleInset, closeTo(sidebarMasterTitleInset, 0.01));
    final wideToggle = find.byKey(const ValueKey('sidebar-master-detail-menu'));

    expect(wideToggle, findsOneWidget);
    expect(tester.getTopLeft(sidebarDetail).dx, closeTo(288, 0.01));

    await tester.tap(wideToggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final midDetailLeft = tester.getTopLeft(sidebarDetail).dx;
    expect(midDetailLeft, greaterThan(0));
    expect(midDetailLeft, lessThan(288));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sidebarDetail).dx, closeTo(0, 0.01));
    expect(find.byTooltip('展开侧边栏'), findsOneWidget);

    await tester.tap(find.byTooltip('展开侧边栏'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sidebarDetail).dx, closeTo(288, 0.01));
    expect(
      find.byKey(const ValueKey('sidebar-master-detail-top-rule')),
      findsOneWidget,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'standard master-detail compact detail is a real independent route',
    (tester) async {
      tester.view.physicalSize = const Size(430, 800);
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

      expect(find.text('项目 1'), findsOneWidget);
      final item = find.byKey(
        const ValueKey('standard-master-item-0'),
        skipOffstage: false,
      );
      expect(
        tester.widget<AppMasterDetailSelectionTile>(item).selected,
        isFalse,
      );

      await tester.tap(find.text('项目 1'));
      await tester.pump();
      expect(
        tester.widget<AppMasterDetailSelectionTile>(item).selected,
        isTrue,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final routeFade = find.byKey(
        const ValueKey('app-master-detail-route-surface-fade'),
        skipOffstage: false,
      );
      final routeSlide = find.byKey(
        const ValueKey('app-master-detail-route-translate'),
        skipOffstage: false,
      );
      expect(routeFade, findsOneWidget);
      expect(routeSlide, findsOneWidget);
      expect(
        tester.widget<FadeTransition>(routeFade).opacity.value,
        inExclusiveRange(0, 1),
      );
      expect(
        tester.widget<Transform>(routeSlide).transform.getTranslation().x,
        greaterThan(0),
      );
      await tester.pumpAndSettle();

      expect(find.text('标准主从 · 项目 1'), findsOneWidget);
      final detailContext = tester.element(find.text('标准主从 · 项目 1'));
      expect(Navigator.of(detailContext).canPop(), isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('项目 1'), findsOneWidget);
      expect(find.text('标准主从 · 项目 1'), findsNothing);
    },
  );

  testWidgets(
    'standard master-only compact view animates detail pane when expanding wide',
    (tester) async {
      tester.view.physicalSize = const Size(430, 800);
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

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));

      final opacity = find.byKey(
        const ValueKey('app-content-page-switcher-initial-opacity'),
      );
      final translation = find.byKey(
        const ValueKey('app-content-page-switcher-initial-translation'),
      );
      expect(opacity, findsOneWidget);
      expect(translation, findsOneWidget);
      expect(tester.widget<Opacity>(opacity).opacity, inExclusiveRange(0, 1));
      expect(
        tester.widget<Transform>(translation).transform.getTranslation().x,
        greaterThan(0),
      );

      await tester.pumpAndSettle();
      expect(find.text('标准主从 · 项目 1'), findsOneWidget);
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
}

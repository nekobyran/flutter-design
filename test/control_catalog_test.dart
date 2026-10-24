import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_responsive_grid.dart';

void main() {
  Future<void> pumpCatalog(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
    await tester.pumpAndSettle();
  }

  /// Reads the resolved column count off the real grid delegate.
  int catalogColumns(WidgetTester tester) {
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    return delegate.crossAxisCount;
  }

  test(
    'media progress motion and toast controls are registered as owned controls',
    () {
      const expected = {
        'app-video-player',
        'app-image-viewer-editor',
        'app-text-editor',
        'app-music-player',
        'app-wavy-progress-indicator',
        'app-seamless-card',
        'app-dynamic-island-message',
        'app-toast',
      };
      final matches = controlCatalog.where(
        (item) => expected.contains(item.id),
      );
      expect(matches.map((item) => item.id).toSet(), expected);
      expect(matches.every((item) => item.owned), isTrue);
      expect(
        controlCatalog.map((item) => item.id).toSet().length,
        controlCatalog.length,
      );
      expect(
        controlCatalog.where((item) => item.owned).length,
        greaterThanOrEqualTo(expected.length),
      );
    },
  );

  testWidgets('control catalog narrows to two columns on a phone viewport', (
    tester,
  ) async {
    expect(controlCatalog.take(2).map((item) => item.id).toList(), [
      'app-motion-effects',
      'app-master-detail',
    ]);
    await pumpCatalog(tester, const Size(430, 900));

    expect(find.text('AppFilePickerButton'), findsOneWidget);
    expect(find.text('自绘文件选择器'), findsOneWidget);
    expect(find.text('AppMoreWaysToOpenButton'), findsOneWidget);
    expect(find.text('更多方式打开'), findsOneWidget);

    // 430 - 40 padding = 390 usable px: two columns at ~188 px.
    expect(catalogColumns(tester), 2);
  });

  testWidgets('control catalog sizes the grid from its available width', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));
    expect(
      find.byKey(const ValueKey('control-catalog-grid')),
      findsOneWidget,
      reason: 'the catalog grid keeps its stable test key',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('control-catalog-grid')),
        matching: find.byType(GridView),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<AppResponsiveGrid>(
            find.byKey(const ValueKey('control-catalog-grid')),
          )
          .density!
          .maxItemWidth,
      ControlCatalogPage.maxCardWidth,
    );
  });

  testWidgets('control catalog derives columns from available width', (
    tester,
  ) async {
    // 860 usable px: three columns at ~277 px each. The previous
    // orientation-based rule forced four landscape columns here, which
    // squeezed every card to ~204 px.
    await pumpCatalog(tester, const Size(900, 430));

    expect(catalogColumns(tester), 3);
  });

  testWidgets('control catalog adds columns as the window grows', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(1920, 1080));

    // 1880 usable px: six columns at ~299 px each.
    expect(catalogColumns(tester), 6);
  });

  testWidgets('catalog columns follow the width the sidebar leaves behind', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Mirrors the shell contract: the grid sits beside a sidebar that is 224
    // wide expanded and 60 wide icon-only. One window, two usable widths.
    Future<int> columnsFor(double sidebarWidth) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                SizedBox(width: sidebarWidth),
                const Expanded(child: ControlCatalogPage()),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return catalogColumns(tester);
    }

    const expanded = AppAdaptiveNavigationBar.sidebarExpandedWidth;
    const iconOnly = AppAdaptiveNavigationBar.sidebarIconOnlyWidth;

    // 1440 px window with the sidebar expanded: the grid sees whatever 1440
    // minus the sidebar and the page padding leaves, and settles on four
    // columns.
    expect(await columnsFor(expanded), 4);
    // Same window, sidebar collapsed to icons. The grid gains the difference in
    // width but still stays on four columns -- the extra room is not enough to
    // cross the sticky band into a fifth.
    expect(await columnsFor(iconOnly), 4);

    tester.view.physicalSize = const Size(1100, 900);
    await tester.pumpAndSettle();
    // Narrower window: both sidebar states drop the grid to three columns.
    expect(await columnsFor(expanded), 3);
    expect(await columnsFor(iconOnly), 3);
  });
}

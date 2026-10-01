import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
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

  test('media motion and toast controls are registered as owned controls', () {
    const expected = {
      'app-video-player',
      'app-image-viewer-editor',
      'app-text-editor',
      'app-music-player',
      'app-seamless-card',
      'app-dynamic-island-message',
      'app-toast',
    };
    final matches = controlCatalog.where((item) => expected.contains(item.id));
    expect(matches.map((item) => item.id).toSet(), expected);
    expect(matches.every((item) => item.owned), isTrue);
    expect(controlCatalog.length, 39);
    expect(controlCatalog.where((item) => item.owned).length, 24);
  });

  testWidgets('control catalog narrows to two columns on a phone viewport', (
    tester,
  ) async {
    expect(controlCatalog.take(2).map((item) => item.id).toList(), [
      'app-master-detail',
      'app-sidebar-master-detail',
    ]);
    await pumpCatalog(tester, const Size(430, 900));

    expect(find.text('AppFilePicker'), findsOneWidget);
    expect(find.text('AppMoreWaysToOpen'), findsOneWidget);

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

    // Mirrors the shell contract: the grid sits beside a sidebar that is 264
    // wide expanded and 72 wide icon-only. One window, two usable widths.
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

    // 1440 - 264 - 40 = 1136 usable px -> four columns at ~273 px.
    expect(await columnsFor(264), 4);
    // 1440 - 72 - 40 = 1328 usable px -> four columns at ~321 px.
    expect(await columnsFor(72), 4);

    tester.view.physicalSize = const Size(1100, 900);
    await tester.pumpAndSettle();
    // 1100 - 264 - 40 = 796 usable px -> three columns at ~256 px.
    expect(await columnsFor(264), 3);
    // 1100 - 72 - 40 = 988 usable px -> three columns at ~320 px.
    expect(await columnsFor(72), 3);
  });
}

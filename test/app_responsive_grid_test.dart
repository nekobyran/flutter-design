import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_responsive_grid.dart';

int _columnsOf(WidgetTester tester) {
  final grid = tester.widget<GridView>(find.byType(GridView));
  final delegate =
      grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
  return delegate.crossAxisCount;
}

Future<void> _pumpGrid(
  WidgetTester tester, {
  required double width,
  double? constrainedWidth,
  double minItemWidth = 280,
  double maxItemWidth = 340,
  int maxColumns = 8,
  int minColumns = 1,
  EdgeInsets padding = EdgeInsets.zero,
  int itemCount = 6,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final grid = AppResponsiveGrid(
    minItemWidth: minItemWidth,
    maxItemWidth: maxItemWidth,
    maxColumns: maxColumns,
    minColumns: minColumns,
    padding: padding,
    itemCount: itemCount,
    itemBuilder: (context, index) =>
        SizedBox(key: ValueKey('grid-item-$index'), child: const Text('card')),
  );

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: constrainedWidth == null
            ? grid
            : Center(
                child: SizedBox(width: constrainedWidth, child: grid),
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('resolveAdaptiveColumnCount', () {
    test('splits into as many at-or-above-minimum columns as fit', () {
      // 1168 usable: 3 columns of ~380, over the 340 cap, so a fourth is added.
      expect(resolveAdaptiveColumnCount(availableWidth: 1168, spacing: 14), 4);
      // 874 usable: 2 columns of 430 is over the cap -> 3 columns of ~286.
      expect(resolveAdaptiveColumnCount(availableWidth: 874, spacing: 14), 3);
      // 390 usable: 1 column of 390 is over the cap -> 2 columns of 188. The
      // minimum cannot be honoured here, so the cap wins and the grid stays at
      // the smallest count that is not a single stretched card.
      expect(resolveAdaptiveColumnCount(availableWidth: 390, spacing: 14), 2);
    });

    test('never drops below minColumns on a narrow or empty viewport', () {
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: 100,
          spacing: 14,
          minColumns: 2,
        ),
        2,
      );
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: 0,
          spacing: 14,
          minColumns: 1,
        ),
        1,
      );
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: double.infinity,
          spacing: 14,
          minColumns: 3,
        ),
        3,
      );
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: double.nan,
          spacing: 14,
          minColumns: 3,
        ),
        3,
      );
    });

    test('stops at maxColumns on an ultra-wide viewport', () {
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: 8000,
          spacing: 14,
          maxColumns: 8,
        ),
        8,
      );
      expect(
        resolveAdaptiveColumnCount(
          availableWidth: 8000,
          spacing: 14,
          maxColumns: 12,
        ),
        12,
      );
    });

    test('widening never reduces the column count', () {
      var previous = 0;
      for (var width = 200.0; width <= 4000; width += 7) {
        final columns = resolveAdaptiveColumnCount(
          availableWidth: width,
          spacing: 14,
        );
        expect(
          columns,
          greaterThanOrEqualTo(previous),
          reason: 'column count regressed at width $width',
        );
        previous = columns;
      }
    });

    test('keeps item width inside the band whenever the cap allows it', () {
      for (var width = 600.0; width <= 4000; width += 11) {
        final columns = resolveAdaptiveColumnCount(
          availableWidth: width,
          spacing: 14,
          maxColumns: 8,
        );
        final itemWidth = resolveAdaptiveItemWidth(
          availableWidth: width,
          columns: columns,
          spacing: 14,
        );
        if (itemWidth > 340 && columns < 8) {
          fail('width $width yielded $columns columns of $itemWidth px');
        }
      }
    });
  });

  group('AppResponsiveGrid', () {
    testWidgets('drives column count from its own constraints', (tester) async {
      // 1168 usable at the default band -> four columns.
      await _pumpGrid(tester, width: 1168);
      expect(_columnsOf(tester), 4);
    });

    testWidgets('responds to a constrained parent, not the window', (
      tester,
    ) async {
      // The window is wide enough for a very large grid, but the parent hands
      // the grid only 640 px. A MediaQuery-driven grid would ignore this.
      await _pumpGrid(tester, width: 2560, constrainedWidth: 640);
      // 640 usable: 2 columns of 313 -> inside the band.
      expect(_columnsOf(tester), 2);
    });

    testWidgets('subtracts padding before resolving columns', (tester) async {
      await _pumpGrid(
        tester,
        width: 1200,
        padding: const EdgeInsets.symmetric(horizontal: 20),
      );
      // 1160 usable after padding -> four columns at ~279 px.
      expect(_columnsOf(tester), 4);
    });

    testWidgets('honours a caller-supplied maxColumns', (tester) async {
      await _pumpGrid(tester, width: 3000, maxColumns: 4);
      expect(_columnsOf(tester), 4);
    });

    testWidgets('honours a caller-supplied minimum column count and width', (
      tester,
    ) async {
      await _pumpGrid(
        tester,
        width: 430,
        minColumns: 2,
        minItemWidth: 200,
        maxItemWidth: 260,
      );
      expect(_columnsOf(tester), 2);
    });

    testWidgets('rebuilds columns when its parent resizes', (tester) async {
      final handle = ValueNotifier<double>(640);
      addTearDown(handle.dispose);

      tester.view.physicalSize = const Size(2560, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<double>(
              valueListenable: handle,
              builder: (context, width, _) => Center(
                child: SizedBox(
                  width: width,
                  child: AppResponsiveGrid(
                    itemCount: 6,
                    itemBuilder: (context, index) => const SizedBox(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_columnsOf(tester), 2);

      handle.value = 1200;
      await tester.pumpAndSettle();
      expect(_columnsOf(tester), 4);

      handle.value = 400;
      await tester.pumpAndSettle();
      expect(_columnsOf(tester), 2);
    });
  });
}

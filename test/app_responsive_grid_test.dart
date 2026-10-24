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
  double minItemWidth = 260,
  double maxItemWidth = 320,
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

    test('drops to two columns while two columns still fit the band', () {
      // Regression: the sticky resolver used to measure its dead band in item
      // pixels, so the band between two and three columns was 96 px wide in
      // window terms. That held three columns at this width even though three
      // columns squeeze the cards to ~207 px while two columns sit at 318 px,
      // comfortably inside the 260-320 band.
      final columns = resolveAdaptiveColumnCountFrom(
        availableWidth: 650,
        previousColumns: 3,
      );

      expect(columns, 2);
      expect(
        resolveAdaptiveItemWidth(availableWidth: 650, columns: 2),
        inInclusiveRange(260, 320),
      );
      expect(
        resolveAdaptiveItemWidth(availableWidth: 650, columns: 3),
        lessThan(260),
      );
    });

    test('keeps the dead band the same size at every column count', () {
      // Sweeps one logical pixel at a time from a width where `startColumns` is
      // stable and returns the first width that changes the count.
      double edge(double from, int startColumns, int step) {
        var columns = startColumns;
        for (var width = from; width > 0 && width < 6000; width += step) {
          final next = resolveAdaptiveColumnCountFrom(
            availableWidth: width,
            previousColumns: columns,
          );
          if (next != columns) return width;
          columns = next;
        }
        fail('no column change found from $from stepping $step');
      }

      // Growing edges and shrinking edges for three consecutive boundaries.
      final twoThree = edge(600, 2, 1) - edge(900, 3, -1);
      final threeFour = edge(900, 3, 1) - edge(1200, 4, -1);
      final fourFive = edge(1200, 4, 1) - edge(1500, 5, -1);

      // An item-space band grows with the column count, which is what made the
      // grid cling to a low count. A window-space band is flat by construction.
      expect(twoThree, closeTo(threeFour, 2));
      expect(threeFour, closeTo(fourFive, 2));
      expect(twoThree, closeTo(48, 2));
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

    testWidgets('slides cards from their old slot to the new one', (
      tester,
    ) async {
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
                    itemBuilder: (context, index) =>
                        SizedBox(key: ValueKey('ref-item-$index')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_columnsOf(tester), 2);

      // Settled geometry at two columns: item 1 sits in the second column of
      // the first row, item 4 in the second column of the third row.
      final before = tester.getTopLeft(
        find.byKey(const ValueKey('ref-item-4')),
      );

      handle.value = 1200;
      // One frame: the delegate already switched to four columns, but the card
      // is still painted near its old slot because the slide just started.
      await tester.pump();
      final mid = tester.getTopLeft(find.byKey(const ValueKey('ref-item-4')));
      expect(
        (mid - before).distance,
        greaterThan(1),
        reason: 'the reflow must still be in flight on the first frame',
      );

      await tester.pumpAndSettle();
      final after = tester.getTopLeft(find.byKey(const ValueKey('ref-item-4')));
      expect(
        (after - before).distance,
        greaterThan((mid - before).distance),
        reason: 'the card keeps travelling toward its new slot',
      );
    });

    testWidgets('skips the reflow when animations are disabled', (
      tester,
    ) async {
      final handle = ValueNotifier<double>(640);
      addTearDown(handle.dispose);

      tester.view.physicalSize = const Size(2560, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ValueListenableBuilder<double>(
                valueListenable: handle,
                builder: (context, width, _) => Center(
                  child: SizedBox(
                    width: width,
                    child: AppResponsiveGrid(
                      itemCount: 6,
                      itemBuilder: (context, index) =>
                          SizedBox(key: ValueKey('still-item-$index')),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      handle.value = 1200;
      await tester.pump();
      // With animations disabled the card must already be at its final slot on
      // the very first frame.
      final slot = tester.getTopLeft(
        find.byKey(const ValueKey('still-item-4')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('still-item-4'))),
        slot,
      );
      expect(_columnsOf(tester), 4);
    });

    testWidgets('interpolates card width during the reflow', (tester) async {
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
                    itemBuilder: (context, index) =>
                        SizedBox(key: ValueKey('w-item-$index')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Two columns at 640 px give cards of (640 - 14) / 2 = 313 px.
      final wide = tester.getSize(find.byKey(const ValueKey('w-item-0'))).width;
      expect(wide, closeTo(313, 1));

      handle.value = 1200;
      // Sample mid-flight. The very first frame still shows the old width
      // because the controller has not ticked yet, so step into the slide.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getSize(find.byKey(const ValueKey('w-item-0'))).width;

      await tester.pumpAndSettle();
      // Four columns at 1200 px give cards of (1200 - 42) / 4 = 289.5 px.
      final narrow = tester
          .getSize(find.byKey(const ValueKey('w-item-0')))
          .width;
      expect(narrow, closeTo(289.5, 1));

      // The card must pass through intermediate widths instead of snapping
      // straight to the final one.
      expect(
        mid,
        lessThan(wide - 1),
        reason: 'the card must already be shrinking mid-slide',
      );
      expect(
        mid,
        greaterThan(narrow + 1),
        reason: 'the card must not snap to its final width immediately',
      );
    });

    testWidgets('holds its column count inside the hysteresis band', (
      tester,
    ) async {
      final handle = ValueNotifier<double>(1200);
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
      expect(_columnsOf(tester), 4);

      // Nudge across the old hard boundary and back. The dead band must absorb
      // both moves, so the count never changes and the grid cannot flicker.
      for (final width in <double>[1210, 1230, 1250, 1270, 1250, 1230, 1210]) {
        handle.value = width;
        await tester.pumpAndSettle();
        expect(
          _columnsOf(tester),
          4,
          reason: 'width $width sits inside the dead band around 4 columns',
        );
      }
    });
  });

  group('AppResponsiveGridDensity', () {
    Future<void> pumpWithDensity(
      WidgetTester tester,
      TargetPlatform platform, {
      double? itemExtent,
    }) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true, platform: platform),
          home: Scaffold(
            body: Builder(
              builder: (context) => AppResponsiveGrid(
                density: AppResponsiveGridDensity.of(context),
                itemExtent: itemExtent,
                itemCount: 4,
                itemBuilder: (context, index) => const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    SliverGridDelegateWithFixedCrossAxisCount delegate(WidgetTester tester) =>
        tester.widget<GridView>(find.byType(GridView)).gridDelegate
            as SliverGridDelegateWithFixedCrossAxisCount;

    testWidgets('desktop preset tightens extent and gaps', (tester) async {
      await pumpWithDensity(tester, TargetPlatform.windows);

      expect(delegate(tester).mainAxisExtent, 128);
      expect(delegate(tester).crossAxisSpacing, 12);
      expect(delegate(tester).mainAxisSpacing, 12);
      expect(_columnsOf(tester), 4);
    });

    testWidgets('touch keeps the catalogs standard extent', (tester) async {
      await pumpWithDensity(tester, TargetPlatform.android);

      expect(delegate(tester).mainAxisExtent, 240);
      expect(delegate(tester).crossAxisSpacing, 14);
    });

    testWidgets('an explicit extent overrides the desktop preset', (
      tester,
    ) async {
      await pumpWithDensity(tester, TargetPlatform.windows, itemExtent: 96);

      expect(delegate(tester).mainAxisExtent, 96);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

const sizes = [
  AppResponsiveGridItemSizing(
    minWidth: 180,
    preferredWidth: 210,
    maxWidth: 260,
    height: 112,
  ),
  AppResponsiveGridItemSizing(
    minWidth: 300,
    preferredWidth: 380,
    maxWidth: 520,
    height: 180,
    flex: 2,
  ),
  AppResponsiveGridItemSizing(
    minWidth: 260,
    preferredWidth: 320,
    maxWidth: 440,
    aspectRatio: 16 / 9,
  ),
];

Future<void> pumpSizedGrid(
  WidgetTester tester, {
  required ValueNotifier<double> width,
  int count = 12,
  int maxColumns = 8,
  ScrollController? controller,
  bool rtl = false,
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = const Size(1400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            body: ValueListenableBuilder<double>(
              valueListenable: width,
              builder: (_, value, _) => Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: value,
                  height: 600,
                  child: AppResponsiveGrid(
                    itemCount: count,
                    controller: controller,
                    maxColumns: maxColumns,
                    itemSizingBuilder: (_, index) =>
                        sizes[index % sizes.length],
                    itemBuilder: (_, index) => SizedBox(
                      key: ValueKey('sized-$index'),
                      child: index == 0
                          ? const _Counter()
                          : Text('Card $index'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dynamic sizing and uniform mode preserve the mounted card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var mixed = true;
    var preferred = 320.0;
    late StateSetter update;
    AppResponsiveGridLayout? measured;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return AppResponsiveGrid(
                itemCount: 6,
                itemSizingBuilder: mixed
                    ? (_, index) => AppResponsiveGridItemSizing(
                        minWidth: 180,
                        preferredWidth: index == 0 ? preferred : 200,
                        maxWidth: index == 0 ? 600 : 200,
                        height: 120,
                      )
                    : null,
                layoutBuilder: (_, layout, grid) {
                  measured = layout;
                  return grid;
                },
                itemBuilder: (_, index) =>
                    index == 0 ? const _Counter() : Text('Other $index'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count 0'));
    await tester.pump();
    final before = measured!.itemRects.first.width;
    update(() => preferred = 580);
    await tester.pumpAndSettle();
    expect(measured!.itemRects.first.width, greaterThan(before));
    expect(find.text('Count 1'), findsOneWidget);
    update(() => mixed = false);
    await tester.pumpAndSettle();
    expect(
      measured!.columns,
      resolveAdaptiveColumnCount(
        availableWidth: 1000,
        minItemWidth: 260,
        maxItemWidth: 320,
        spacing: 14,
        minColumns: 1,
        maxColumns: 8,
      ),
    );
    expect(find.text('Count 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('different card types have actual bounded widths and heights', (
    tester,
  ) async {
    final width = ValueNotifier(920.0);
    addTearDown(width.dispose);
    await pumpSizedGrid(tester, width: width);
    final measured = [
      for (var i = 0; i < 3; i++)
        tester.getSize(find.byKey(ValueKey('sized-$i'))),
    ];
    for (var i = 0; i < 3; i++) {
      expect(
        measured[i].width,
        inInclusiveRange(sizes[i].minWidth, sizes[i].maxWidth),
      );
    }
    expect(measured[1].width - measured[0].width, greaterThan(100));
    expect(measured[0].height, 112);
    expect(measured[1].height, 180);
    expect(measured[2].width / measured[2].height, closeTo(16 / 9, .0001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow parents constrain all card types without overflowing', (
    tester,
  ) async {
    final width = ValueNotifier(240.0);
    addTearDown(width.dispose);
    await pumpSizedGrid(tester, width: width);
    for (var i = 0; i < 3; i++) {
      final rect = tester.getRect(find.byKey(ValueKey('sized-$i')));
      expect(rect.width, 240);
      expect(rect.right, lessThanOrEqualTo(240.001));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('row limits keep every card in order and RTL mirrors positions', (
    tester,
  ) async {
    final width = ValueNotifier(920.0);
    addTearDown(width.dispose);
    await pumpSizedGrid(tester, width: width, maxColumns: 2, rtl: true);
    final first = tester.getRect(find.byKey(const ValueKey('sized-0')));
    final second = tester.getRect(find.byKey(const ValueKey('sized-1')));
    final third = tester.getRect(find.byKey(const ValueKey('sized-2')));
    expect(first.left, greaterThan(second.left));
    expect(third.top, greaterThanOrEqualTo(second.bottom + 14));
  });

  testWidgets(
    'interrupted reflow preserves interactive child state and hit testing',
    (tester) async {
      final width = ValueNotifier(920.0);
      addTearDown(width.dispose);
      await pumpSizedGrid(tester, width: width);
      await tester.tap(find.text('Count 0'));
      await tester.pump();
      width.value = 580;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      width.value = 400;
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Count 1'), findsOneWidget);
      await tester.tap(find.text('Count 1'));
      await tester.pump();
      expect(find.text('Count 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('lazy variable-height grid can scroll to its last card', (
    tester,
  ) async {
    final width = ValueNotifier(540.0);
    final controller = ScrollController();
    addTearDown(width.dispose);
    addTearDown(controller.dispose);
    await pumpSizedGrid(
      tester,
      width: width,
      count: 90,
      controller: controller,
    );
    expect(find.byKey(const ValueKey('sized-89')), findsNothing);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sized-89')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'reduced motion places mixed cards directly in their final bounds',
    (tester) async {
      final width = ValueNotifier(920.0);
      addTearDown(width.dispose);
      await pumpSizedGrid(tester, width: width, reducedMotion: true);
      width.value = 400;
      await tester.pump();
      final rect = tester.getRect(find.byKey(const ValueKey('sized-1')));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const ValueKey('sized-1'))), rect);
    },
  );
}

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var value = 0;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => value++),
    child: Text('Count $value'),
  );
}

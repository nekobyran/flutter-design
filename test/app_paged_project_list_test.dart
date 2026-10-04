import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  Widget buildList({
    required int pageSize,
    required int currentPage,
    required ValueChanged<int> onPageChanged,
    int itemCount = 9,
    double width = 1200,
    double height = 560,
    List<int>? items,
  }) {
    final values = items ?? List<int>.generate(itemCount, (index) => index);
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            height: height,
            child: AppPagedProjectList<int>(
              items: values,
              pageSize: pageSize,
              currentPage: currentPage,
              onPageChanged: onPageChanged,
              minItemWidth: 220,
              maxItemWidth: 300,
              spacing: 12,
              padding: const EdgeInsets.all(16),
              itemExtent: 120,
              itemBuilder: (context, item, index) => ColoredBox(
                key: ValueKey('paged-item-$item'),
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: Center(child: Text('项目 $item')),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows one fixed page and all boundary navigation buttons', (
    tester,
  ) async {
    var page = 1;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => buildList(
          pageSize: 3,
          currentPage: page,
          onPageChanged: (value) => setState(() => page = value),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('第 1 页 / 共 3 页'), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-3')), findsNothing);
    expect(
      find.byKey(const ValueKey('paged-project-list-first-page')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('paged-project-list-prev-page')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('paged-project-list-next-page')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('paged-project-list-last-page')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey('paged-project-list-next-page')),
    );
    await tester.pumpAndSettle();

    expect(find.text('第 2 页 / 共 3 页'), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-5')), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-6')), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('paged-project-list-last-page')),
    );
    await tester.pumpAndSettle();
    expect(find.text('第 3 页 / 共 3 页'), findsOneWidget);
    expect(find.byKey(const ValueKey('paged-item-8')), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('paged-project-list-first-page')),
    );
    await tester.pumpAndSettle();
    expect(find.text('第 1 页 / 共 3 页'), findsOneWidget);
  });

  testWidgets('uses adaptive columns for the available width', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      buildList(
        pageSize: 8,
        currentPage: 1,
        onPageChanged: (_) {},
        width: 1200,
      ),
    );
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('paged-project-list-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, greaterThanOrEqualTo(4));
  });

  testWidgets('empty state keeps navigation stable', (tester) async {
    await tester.pumpWidget(
      buildList(
        pageSize: 4,
        currentPage: 1,
        onPageChanged: (_) {},
        items: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('暂无项目'), findsOneWidget);
    expect(find.text('第 0 页 / 共 0 页'), findsOneWidget);

    final firstButton = tester.widget<IconButton>(
      find.byKey(const ValueKey('paged-project-list-first-page')),
    );
    expect(firstButton.constraints?.minWidth, 48);
    expect(firstButton.constraints?.minHeight, 48);
  });
}

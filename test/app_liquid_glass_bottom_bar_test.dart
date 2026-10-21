import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('glass prewarm shares one upstream initialization future', (
    tester,
  ) async {
    // Flutter widget tests default to Android; the real Windows target uses
    // upstream's standard-quality preload without Android premium shaders.
    final previousPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final first = AppLiquidGlassPage.prewarm();
      final second = AppLiquidGlassPage.prewarm();
      expect(identical(first, second), isTrue);
      await first;
    } finally {
      debugDefaultTargetPlatformOverride = previousPlatform;
    }
  });

  testWidgets('showcase navigation paints on the first frame', (tester) async {
    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    expect(find.byKey(const ValueKey('control-catalog-grid')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass tab changes preserve one live scrollable page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final semantics = tester.ensureSemantics();
    var selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppLiquidGlassPage(
            body: ListView.builder(
              key: const ValueKey('glass-scrollable-content'),
              controller: controller,
              itemCount: 40,
              itemBuilder: (context, index) =>
                  SizedBox(height: 90, child: Text('Background item $index')),
            ),
            bottomNavigationBar: AppLiquidGlassBottomBar(
              destinations: const [
                AppDestination('首页', Icons.home_outlined, Icons.home),
                AppDestination('搜索', Icons.search, Icons.saved_search),
              ],
              selectedIndex: selected,
              onDestinationSelected: (value) =>
                  setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.drag(
      find.byKey(const ValueKey('glass-scrollable-content')),
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    expect(controller.position.isScrollingNotifier.value, isFalse);
    final beforeTab = controller.offset;
    expect(beforeTab, greaterThan(0));

    // The upstream bar draws a second, excluded label for magnification.
    // Its interactive semantics node uniquely identifies the real tab.
    final searchTab = find.bySemanticsLabel('搜索');
    expect(searchTab, findsOneWidget);
    await tester.tap(searchTab);
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, 1);
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      1,
    );
    expect(controller.offset, closeTo(beforeTab, 1));
    expect(
      find.byKey(const ValueKey('glass-scrollable-content')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

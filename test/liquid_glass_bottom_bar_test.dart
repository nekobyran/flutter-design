import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  const destinations = [
    AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
    AppDestination('搜索', Icons.search_outlined, Icons.search_rounded),
    AppDestination('设置', Icons.settings_outlined, Icons.settings_rounded),
  ];

  testWidgets(
    'liquid glass bar exposes a moving glass lens and selection semantics',
    (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => AppLiquidGlassPage(
              body: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue, Colors.purple, Colors.orange],
                  ),
                ),
                child: SizedBox.expand(),
              ),
              bottomNavigationBar: AppLiquidGlassBottomBar(
                destinations: destinations,
                selectedIndex: selected,
                onDestinationSelected: (value) {
                  setState(() => selected = value);
                },
              ),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('app-liquid-glass-bottom-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('app-liquid-glass-lens')),
        findsOneWidget,
      );

      final home = tester.getSemantics(
        find.byKey(const ValueKey('app-liquid-glass-destination-首页')),
      );
      expect(home.flagsCollection.isSelected == Tristate.isTrue, isTrue);

      await tester.tap(
        find.byKey(const ValueKey('app-liquid-glass-destination-搜索')),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(selected, 1);
      final search = tester.getSemantics(
        find.byKey(const ValueKey('app-liquid-glass-destination-搜索')),
      );
      expect(search.flagsCollection.isSelected == Tristate.isTrue, isTrue);
    },
  );

  testWidgets(
    'liquid glass selection settles immediately with reduced motion',
    (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StatefulBuilder(
              builder: (context, setState) => AppLiquidGlassPage(
                body: const SizedBox.expand(),
                bottomNavigationBar: AppLiquidGlassBottomBar(
                  destinations: destinations,
                  selectedIndex: selected,
                  onDestinationSelected: (value) {
                    setState(() => selected = value);
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey('app-liquid-glass-destination-设置')),
      );
      await tester.pump();

      expect(selected, 2);
      final lens = tester.widget<AnimatedPositioned>(
        find.byKey(const ValueKey('app-liquid-glass-lens')),
      );
      expect(lens.duration, Duration.zero);
    },
  );
  testWidgets('page captures one body and preserves scroll across selection', (
    tester,
  ) async {
    var mounts = 0;
    var selected = 0;
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppLiquidGlassPage(
            body: _MountProbe(
              onMount: () => mounts++,
              child: ListView.builder(
                controller: controller,
                itemCount: 60,
                itemExtent: 60,
                itemBuilder: (_, index) => Text('Background item $index'),
              ),
            ),
            bottomNavigationBar: AppLiquidGlassBottomBar(
              destinations: destinations,
              selectedIndex: selected,
              onDestinationSelected: (value) =>
                  setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(LiquidGlassView), findsOneWidget);
    expect(find.byType(LiquidGlassLens), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(LiquidGlassLens),
        matching: find.byType(LiquidGlassView),
      ),
      findsOneWidget,
    );
    final view = tester.widget<LiquidGlassView>(find.byType(LiquidGlassView));
    expect(view.realTimeCapture, isTrue);
    expect(view.regionCapture, isTrue);
    controller.jumpTo(320);
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tap(
      find.byKey(const ValueKey('app-liquid-glass-destination-搜索')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, 1);
    expect(mounts, 1);
    expect(controller.offset, 320);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}

class _MountProbe extends StatefulWidget {
  const _MountProbe({required this.onMount, required this.child});
  final VoidCallback onMount;
  final Widget child;
  @override
  State<_MountProbe> createState() => _MountProbeState();
}

class _MountProbeState extends State<_MountProbe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

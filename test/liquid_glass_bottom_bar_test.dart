import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  const destinations = [
    AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
    AppDestination('搜索', Icons.search_outlined, Icons.search_rounded),
    AppDestination('设置', Icons.settings_outlined, Icons.settings_rounded),
  ];

  testWidgets(
    'upstream glass bar keeps controlled selection and tab semantics',
    (tester) async {
      var selected = 0;
      final semantics = tester.ensureSemantics();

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
      expect(find.byType(GlassTabBar), findsOneWidget);

      final home = tester.getSemantics(find.bySemanticsLabel('首页'));
      expect(home.flagsCollection.isSelected == Tristate.isTrue, isTrue);

      // The upstream bar also paints an ExcludeSemantics magnification copy of
      // each label, so `find.text` is ambiguous. Tap the real, unique tab
      // semantics node that owns selection instead.
      await tester.tap(find.bySemanticsLabel('搜索'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(selected, 1);
      expect(
        tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
        1,
      );
      final search = tester.getSemantics(find.bySemanticsLabel('搜索'));
      expect(search.flagsCollection.isSelected == Tristate.isTrue, isTrue);
      semantics.dispose();
    },
  );

  testWidgets(
    'liquid glass selection settles immediately with reduced motion',
    (tester) async {
      var selected = 0;
      final semantics = tester.ensureSemantics();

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

      await tester.tap(find.bySemanticsLabel('设置'));
      await tester.pump();

      expect(selected, 2);
      expect(
        tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
        2,
      );
      semantics.dispose();
    },
  );
  testWidgets('page captures one body and preserves scroll across selection', (
    tester,
  ) async {
    var mounts = 0;
    var selected = 0;
    final controller = ScrollController();
    final semantics = tester.ensureSemantics();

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
    expect(find.byType(GlassPage), findsOneWidget);
    expect(find.byType(GlassTabBar), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(GlassTabBar),
        matching: find.byType(GlassPage),
      ),
      findsOneWidget,
    );
    final page = tester.widget<GlassPage>(find.byType(GlassPage));
    expect(page.enableBackgroundSampling, isTrue);
    controller.jumpTo(320);
    await tester.pump(const Duration(milliseconds: 32));
    await tester.tap(find.bySemanticsLabel('搜索'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(selected, 1);
    expect(mounts, 1);
    expect(controller.offset, 320);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    semantics.dispose();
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

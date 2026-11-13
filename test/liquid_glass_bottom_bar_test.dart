import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  const destinations = [
    AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
    AppDestination('搜索', Icons.search_outlined, Icons.search_rounded),
    AppDestination('设置', Icons.settings_outlined, Icons.settings_rounded),
  ];

  testWidgets('glass bar keeps controlled selection and tab semantics', (
    tester,
  ) async {
    var selected = 0;
    final semantics = tester.ensureSemantics();
    try {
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
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const ValueKey('app-liquid-glass-bottom-bar')),
        findsOneWidget,
      );

      final home = tester.getSemantics(find.bySemanticsLabel('首页'));
      expect(home.flagsCollection.isSelected == Tristate.isTrue, isTrue);

      await tester.tap(find.bySemanticsLabel('搜索'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(selected, 1);
      final search = tester.getSemantics(find.bySemanticsLabel('搜索'));
      expect(search.flagsCollection.isSelected == Tristate.isTrue, isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('glass selection settles immediately with reduced motion', (
    tester,
  ) async {
    var selected = 0;
    final semantics = tester.ensureSemantics();
    try {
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
      final settings = tester.getSemantics(find.bySemanticsLabel('设置'));
      expect(settings.flagsCollection.isSelected == Tristate.isTrue, isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('page captures one body and preserves scroll across selection', (
    tester,
  ) async {
    var mounts = 0;
    var selected = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final semantics = tester.ensureSemantics();
    try {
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
      await tester.pump(const Duration(milliseconds: 300));
      expect(mounts, 1);
      expect(controller.position.maxScrollExtent, greaterThan(0));

      controller.jumpTo(320);
      await tester.pump(const Duration(milliseconds: 32));
      await tester.tap(find.bySemanticsLabel('搜索'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(selected, 1);
      expect(mounts, 1);
      expect(controller.offset, 320);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('directed horizontal drag commits one selection on release', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = 1;
    final commits = <int>[];
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => AppLiquidGlassPage(
              body: const SizedBox.expand(),
              bottomNavigationBar: AppLiquidGlassBottomBar(
                destinations: destinations,
                selectedIndex: selected,
                onDestinationSelected: (value) {
                  commits.add(value);
                  setState(() => selected = value);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Both anchors are public behavior: the bar key and tab semantics.
      final bar = find.byKey(const ValueKey('app-liquid-glass-bottom-bar'));
      final homeTab = find.bySemanticsLabel('首页');
      expect(homeTab, findsOneWidget);
      final barCenter = tester.getCenter(bar);
      final homeCenter = tester.getCenter(homeTab);
      final gesture = await tester.startGesture(barCenter);
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(-48, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(commits, isEmpty);
      await gesture.moveTo(Offset(homeCenter.dx, barCenter.dy));
      await tester.pump(const Duration(milliseconds: 16));
      expect(commits, isEmpty);

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 300));

      expect(commits, [0]);
      expect(selected, 0);
      expect(
        tester
                .getSemantics(find.bySemanticsLabel('首页'))
                .flagsCollection
                .isSelected ==
            Tristate.isTrue,
        isTrue,
      );
    } finally {
      semantics.dispose();
    }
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

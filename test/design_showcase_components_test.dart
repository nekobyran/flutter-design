import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/components/components_page.dart';
import 'package:flutter_design/src/pages/components/interaction_showcase.dart';
import 'package:flutter_design/src/pages/components/showcase_list.dart';
import 'package:flutter_design/src/shared/widgets/app_custom_painted_control.dart';
import 'package:flutter_design/src/shared/widgets/showcase_section.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  Future<void> openComponents(
    WidgetTester tester, {
    Size size = const Size(1440, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        home: const Scaffold(body: ComponentsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  Future<void> pumpShowcase(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(1440, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        home: Scaffold(
          body: ShowcaseStandardScope(
            enabled: true,
            child: ShowcaseScrollScope(
              embedded: true,
              child: SingleChildScrollView(
                key: const PageStorageKey('scoped-showcase-scroll'),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Finder componentList() =>
      find.byKey(const PageStorageKey('all-component-showcases'));

  Future<void> scrollComponentUntilVisible(
    WidgetTester tester,
    Finder target,
  ) async {
    await tester.ensureVisible(target);
    await tester.pump();
  }

  testWidgets('components use one vertical page and expose usage standards', (
    tester,
  ) async {
    await openComponents(tester, size: const Size(1440, 900));

    expect(componentList(), findsOneWidget);
    expect(find.byKey(const ValueKey('component-category-bar')), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ComponentsPage),
        matching: find.byType(IndexedStack),
      ),
      findsNothing,
    );

    final firstStandard = find.byKey(
      const ValueKey('showcase-standard-Material 3 按钮层级'),
    );
    expect(firstStandard, findsOneWidget);
    for (final label in const [
      '适用',
      '禁止',
      '交互',
      '尺寸 / 布局',
      '动效',
      '响应式 / 无障碍',
    ]) {
      expect(
        find.descendant(of: firstStandard, matching: find.text(label)),
        findsOneWidget,
      );
    }

    await scrollComponentUntilVisible(tester, find.text('规范覆盖总览'));
    expect(find.text('规范覆盖总览'), findsOneWidget);
    expect(find.textContaining('条规范已映射'), findsOneWidget);
    expect(componentList(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom painted control exposes bounded canvas and semantics', (
    tester,
  ) async {
    await pumpShowcase(
      tester,
      const InteractionShowcase(mode: InteractionShowcaseMode.controls),
      size: const Size(1440, 900),
    );
    await scrollComponentUntilVisible(
      tester,
      find.byKey(const ValueKey('custom-painted-control-canvas')).first,
    );

    expect(find.text('自绘控件'), findsOneWidget);
    expect(find.byType(AppCustomPaintedSignalControl), findsWidgets);
    final paint = find.byKey(const ValueKey('custom-painted-control-canvas'));
    expect(paint, findsWidgets);
    expect(tester.getSize(paint.first), const Size(176, 112));
    expect(
      tester.getSemantics(find.text('同步进度')),
      matchesSemantics(label: '同步进度', value: '72%'),
    );
    expect(tester.takeException(), isNull);
  });
}

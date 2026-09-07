import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/showcase/interaction_showcase.dart';
import 'support/showcase/showcase_list.dart';
import 'package:flutter_design/src/shared/widgets/app_custom_painted_control.dart';
import 'support/showcase/showcase_section.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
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

  Future<void> scrollComponentUntilVisible(
    WidgetTester tester,
    Finder target,
  ) async {
    await tester.ensureVisible(target);
    await tester.pump();
  }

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

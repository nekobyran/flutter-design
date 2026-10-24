import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';

void main() {
  testWidgets('conversation demo shows one back and returns to catalog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final definition = controlCatalog.singleWhere(
      (item) => item.kind == ControlDemoKind.adaptiveConversationSidebar,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
          platform: TargetPlatform.windows,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                key: const ValueKey('open-conversation-demo'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => ControlTestPage(definition: definition),
                  ),
                ),
                child: const Text('Catalog'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-conversation-demo')));
    await tester.pumpAndSettle();

    expect(find.byType(ControlTestPage), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(find.byType(AppPageHeader), findsNothing);
    expect(
      find.byKey(const ValueKey('app-conversation-demo-detail')),
      findsOneWidget,
    );
    expect(find.text('可复用组件与动效'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(ControlTestPage), findsNothing);
    expect(
      find.byKey(const ValueKey('open-conversation-demo')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('page-level controls use the full test route viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fullPageControls = controlCatalog
        .where(
          (definition) =>
              definition.presentation == ControlDemoPresentation.fullPage,
        )
        .toList(growable: false);
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-sidebar-master-detail'),
    );
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-master-detail'),
    );
    expect(
      fullPageControls.map((item) => item.id),
      contains('app-adaptive-navigation'),
    );

    for (final definition in fullPageControls) {
      await tester.pumpWidget(
        MaterialApp(home: ControlTestPage(definition: definition)),
      );
      if (definition.kind == ControlDemoKind.liquidGlassBottomBar) {
        await tester.pump(const Duration(milliseconds: 300));
      } else {
        await tester.pumpAndSettle();
      }

      final page = find.byKey(ValueKey('full-page-demo-${definition.id}'));
      expect(
        page,
        findsOneWidget,
        reason: '${definition.id} must own its route',
      );
      expect(
        tester.getSize(page),
        const Size(1200, 800),
        reason: '${definition.id} must use the full route viewport',
      );
      if (definition.kind == ControlDemoKind.liquidGlassBottomBar) {
        expect(find.byType(AppPageHeader), findsOneWidget);
        expect(find.byType(AppLiquidGlassPage), findsOneWidget);
        final glassSize = tester.getSize(find.byType(AppLiquidGlassPage));
        expect(glassSize.width, 1200);
        expect(glassSize.height, greaterThan(600));
      }
      expect(tester.takeException(), isNull);
    }
  });
}

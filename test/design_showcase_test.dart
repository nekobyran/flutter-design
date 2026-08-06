import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/pages/components/components_page.dart';
import 'package:flutter_design/src/pages/components/motion_showcase.dart';
import 'package:flutter_design/src/pages/components/selection_showcase.dart';
import 'package:flutter_design/src/pages/components/specification_showcase.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_multi_select_action_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/theme/app_page_transitions.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  test('independent page transition runs at double speed', () {
    const transitions = AppIndependentPageTransitionsBuilder();
    expect(transitions.transitionDuration, const Duration(milliseconds: 140));
    expect(
      transitions.reverseTransitionDuration,
      const Duration(milliseconds: 140),
    );
  });

  Future<void> openComponents(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('组件').first);
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  Finder outerCategory(String label) => find.descendant(
    of: find.byKey(const ValueKey('component-category-bar')),
    matching: find.text(label),
  );

  testWidgets('shows adaptive menu and validated official Material dialog', (
    tester,
  ) async {
    await openComponents(tester);
    await tester.tap(outerCategory('菜单'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('action-menu-trigger')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu-open')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('menu-open'))).width,
      greaterThanOrEqualTo(440),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu-open')), findsNothing);
    final categoryBar = tester.widget<TabBar>(find.byType(TabBar).first);
    expect(categoryBar.controller?.index, 1);

    await tester.tap(find.byKey(const ValueKey('action-menu-trigger')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu-open')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('material-dialog-trigger')));
    await tester.pump();
    final scaleFinder = find.byKey(const ValueKey('app-material-dialog-scale'));
    final fadeFinder = find.byKey(const ValueKey('app-material-dialog-fade'));
    expect(scaleFinder, findsOneWidget);
    expect(fadeFinder, findsOneWidget);
    expect(
      tester.widget<ScaleTransition>(scaleFinder).scale.value,
      appMaterialDialogBeginScale,
    );
    expect(tester.widget<FadeTransition>(fadeFinder).opacity.value, 0);

    await tester.pump(const Duration(milliseconds: 100));
    final midScale = tester.widget<ScaleTransition>(scaleFinder).scale.value;
    final midOpacity = tester.widget<FadeTransition>(fadeFinder).opacity.value;
    final expectedEnterProgress = appMaterialDialogEnterCurve.transform(0.25);
    expect(
      midScale,
      closeTo(
        appMaterialDialogBeginScale +
            (1 - appMaterialDialogBeginScale) * expectedEnterProgress,
        0.0001,
      ),
    );
    expect(midOpacity, closeTo(expectedEnterProgress, 0.0001));

    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey('official-material-dialog')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('创建')),
    );
    await tester.pump();
    expect(find.text('名称不能为空'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(tester.widget<ScaleTransition>(scaleFinder).scale.value, 1);
    await tester.pump(const Duration(milliseconds: 75));
    expect(tester.widget<ScaleTransition>(scaleFinder).scale.value, 1);
    expect(
      tester.widget<FadeTransition>(fadeFinder).opacity.value,
      closeTo(1 - appMaterialDialogExitCurve.transform(0.5), 0.0001),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(categoryBar.controller?.index, 1);

    await tester.tap(find.byKey(const ValueKey('material-dialog-trigger')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('material-dialog-name-field')),
      '动效样板',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('material dialog route removes motion when requested', (
    tester,
  ) async {
    late BuildContext routeContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            routeContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    final route = AppMaterialDialogRoute<void>(
      context: routeContext,
      builder: (_) => const AlertDialog(title: Text('减少动态')),
      reduceMotion: true,
    );
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    route.dispose();
  });

  testWidgets('multi-select bar follows real selection and stays pinned', (
    tester,
  ) async {
    await openComponents(tester);
    await tester.tap(outerCategory('多选'));
    await tester.pumpAndSettle();
    expect(find.text('已选 0'), findsNothing);
    expect(
      find.byKey(const ValueKey('adaptive-multi-select-actions')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('selectable-checkbox-1')));
    await tester.pumpAndSettle();
    expect(find.text('已选 1'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('adaptive-multi-select-actions')),
      findsOneWidget,
    );
    final layout = find.byKey(const ValueKey('pinned-multi-select-layout'));
    final pinnedBar = find.byKey(const ValueKey('pinned-multi-select-bar'));
    final initialBottom = tester.getBottomRight(pinnedBar).dy;
    expect(initialBottom, tester.getBottomRight(layout).dy);

    await tester.drag(
      find
          .descendant(
            of: find.byType(SelectionShowcase),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(pinnedBar).dy, initialBottom);

    await tester.tap(
      find.byKey(const ValueKey('adaptive-multi-select-actions')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('全选'));
    await tester.pumpAndSettle();
    expect(find.text('已选 6'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('adaptive-multi-select-actions')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消全选'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pinned-multi-select-bar')), findsNothing);

    await tester.tap(outerCategory('规范索引'));
    await tester.pumpAndSettle();
    expect(find.textContaining('条规范已映射'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('桌面端'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(SpecificationShowcase),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('桌面端'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile multi-select standard is a full-width 64dp bottom bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: AppPinnedMultiSelectLayout(
            pinnedBarKey: const ValueKey('pinned-multi-select-bar'),
            platform: TargetPlatform.android,
            selectedCount: 1,
            totalCount: 3,
            onToggleSelectAll: () {},
            actions: [
              AppMultiSelectAction(
                label: '复制',
                icon: Icons.copy_rounded,
                onPressed: () {},
              ),
            ],
            child: ListView(children: const [SizedBox(height: 1200)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('pinned-multi-select-bar'));
    expect(tester.getSize(bar), const Size(420, 64));
    expect(tester.getBottomRight(bar).dy, 800);
  });

  testWidgets(
    'escape consumes category then root navigation one layer at a time',
    (tester) async {
      await openComponents(tester);
      await tester.tap(outerCategory('菜单'));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      final categoryBar = tester.widget<TabBar>(find.byType(TabBar).first);
      expect(categoryBar.controller?.index, 0);
      expect(find.text('规范展示'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('从设计系统到真实界面'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('independent page enters opaque while old page fades', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        home: const Scaffold(body: MotionShowcase()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-independent-page')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final detail = find.byKey(
      const ValueKey('independent-motion-detail-page'),
      skipOffstage: false,
    );
    expect(detail, findsOneWidget);
    final enteringFadeFinder = find.ancestor(
      of: detail,
      matching: find.byKey(
        const ValueKey('independent-page-old-fade'),
        skipOffstage: false,
      ),
    );
    final enteringFade = tester.widget<FadeTransition>(
      enteringFadeFinder.first,
    );
    expect(enteringFade.opacity.value, 1);

    final fadeValues = tester
        .widgetList<FadeTransition>(
          find.byKey(
            const ValueKey('independent-page-old-fade'),
            skipOffstage: false,
          ),
        )
        .map((transition) => transition.opacity.value)
        .toList();
    expect(fadeValues.any((value) => value < 1), isTrue);

    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(tester.takeException(), isNull);
  });
}

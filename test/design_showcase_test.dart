import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/pages/components/components_page.dart';
import 'package:flutter_design/src/pages/components/motion_showcase.dart';
import 'package:flutter_design/src/pages/components/selection_showcase.dart';
import 'package:flutter_design/src/pages/components/specification_showcase.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_multi_select_action_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/theme/app_page_transitions.dart';
import 'package:flutter_design/src/theme/app_theme.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  test(
    'independent page transition matches supplied Google Play recording',
    () {
      const transitions = AppIndependentPageTransitionsBuilder();
      expect(transitions.transitionDuration, const Duration(milliseconds: 260));
      expect(
        transitions.reverseTransitionDuration,
        const Duration(milliseconds: 300),
      );
      expect(appIndependentPageTranslationFraction, 0.16);
      expect(appIndependentPageOutgoingFadeCompletion, 0.38);
      expect(appIndependentPageIncomingFadeStart, 0.32);
      expect(appIndependentPageIncomingFadeCompletion, 0.85);
      expect(appIndependentPagePopForegroundMotionCompletion, 0.22);
      expect(appIndependentPagePopForegroundFadeCompletion, 0.26);
      expect(appIndependentPagePopBackgroundFadeStart, 0.15);
      expect(appIndependentPagePopBackgroundFadeCompletion, 1.0);
    },
  );

  test('Animeko desktop layout tokens stay aligned', () {
    expect(AppUiTokens.windowsDefaultWidth, 1301);
    expect(AppUiTokens.windowsDefaultHeight, 855);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(839), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(840), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(1199), 360);
    expect(AppAdaptiveMasterDetailLayout.defaultMasterWidthFor(1200), 412);
  });

  Future<void> openComponents(
    WidgetTester tester, {
    Size size = const Size(1440, 900),
  }) async {
    tester.view.physicalSize = size;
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
    await openComponents(tester, size: const Size(2560, 1440));
    await tester.tap(outerCategory('菜单'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('action-menu-trigger')));
    await tester.pump();
    expect(find.byKey(const ValueKey('menu-open')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 75));
    final menuItemFade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('menu-open')),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(menuItemFade.opacity.value, greaterThan(0));
    expect(menuItemFade.opacity.value, lessThan(1));
    expect(
      tester.getSize(find.byKey(const ValueKey('menu-open'))).width,
      allOf(greaterThanOrEqualTo(176), lessThan(320)),
    );

    final adaptiveMenu = find.byType(AppAdaptiveActionMenu);
    final rootAnchor = tester.widget<MenuAnchor>(
      find
          .descendant(of: adaptiveMenu, matching: find.byType(MenuAnchor))
          .first,
    );
    expect(rootAnchor.clipBehavior, Clip.antiAlias);
    final rootShape = rootAnchor.style?.shape?.resolve(<WidgetState>{});
    expect(rootShape, isA<RoundedRectangleBorder>());
    final radius = (rootShape! as RoundedRectangleBorder).borderRadius.resolve(
      TextDirection.ltr,
    );
    expect(radius.topLeft, radius.topRight);
    expect(radius.topLeft, radius.bottomLeft);
    expect(radius.topLeft, radius.bottomRight);
    await tester.pumpAndSettle();

    final submenuFinder = find.ancestor(
      of: find.text('导出为'),
      matching: find.byType(SubmenuButton),
    );
    final submenu = tester.widget<SubmenuButton>(submenuFinder);
    expect(submenu.clipBehavior, Clip.antiAlias);
    expect(
      submenu.alignmentOffset,
      const Offset(-AppActionMenuMetrics.submenuEdgeOverlap, 0),
    );
    await tester.tap(submenuFinder);
    await tester.pumpAndSettle();
    final childItem = find.ancestor(
      of: find.text('PNG 图片'),
      matching: find.byType(MenuItemButton),
    );
    expect(
      tester.getRect(childItem).left,
      closeTo(
        tester.getRect(submenuFinder).right -
            AppActionMenuMetrics.submenuEdgeOverlap,
        0.6,
      ),
    );

    await tester.tap(submenuFinder);
    await tester.pumpAndSettle();
    expect(find.text('PNG 图片'), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(find.byKey(const ValueKey('menu-open')), findsOneWidget);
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

  testWidgets('landscape master pane uses adaptive Animeko widths', (
    tester,
  ) async {
    const masterKey = ValueKey('adaptive-master-pane');

    Future<void> pumpAtWidth(double width, {double? overrideWidth}) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppAdaptiveMasterDetailLayout(
              masterKey: masterKey,
              masterWidth: overrideWidth,
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAtWidth(1000);
    expect(tester.getSize(find.byKey(masterKey)).width, 360);
    await pumpAtWidth(1301);
    expect(tester.getSize(find.byKey(masterKey)).width, 412);
    await pumpAtWidth(1301, overrideWidth: 300);
    expect(tester.getSize(find.byKey(masterKey)).width, 300);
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

    final countLabel = find.text('已选 1');
    final copyButton = find.ancestor(
      of: find.byIcon(Icons.copy_rounded),
      matching: find.byType(IconButton),
    );
    expect(tester.getRect(copyButton).right, closeTo(416, 0.1));
    expect(
      tester.getRect(copyButton).left - tester.getRect(countLabel).right,
      greaterThan(48),
    );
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

  testWidgets(
    'independent page push and pop match supplied shared-axis fade video',
    (tester) async {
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

      final detail = find.byKey(
        const ValueKey('independent-motion-detail-page'),
        skipOffstage: false,
      );
      final oldPage = find.byKey(
        const ValueKey('open-independent-page'),
        skipOffstage: false,
      );
      expect(detail, findsOneWidget);
      expect(
        find.byKey(
          const ValueKey('independent-page-incoming-cover'),
          skipOffstage: false,
        ),
        findsWidgets,
      );
      expect(
        find.byKey(
          const ValueKey('independent-page-outgoing-slide'),
          skipOffstage: false,
        ),
        findsWidgets,
      );

      await tester.pump(const Duration(milliseconds: 80));
      var incomingFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      final outgoingFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-old-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(outgoingFade.opacity.value, lessThan(0.05));
      expect(incomingFade.opacity.value, closeTo(0, 0.001));
      final incomingSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-cover'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      final outgoingSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-outgoing-slide'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(incomingSlide.position.value.dx, inExclusiveRange(0.0, 0.16));
      expect(outgoingSlide.position.value.dx, inExclusiveRange(-0.16, 0.0));

      await tester.pump(const Duration(milliseconds: 32));
      incomingFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(incomingFade.opacity.value, inInclusiveRange(0.45, 0.56));

      await tester.pump(const Duration(milliseconds: 32));
      incomingFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(incomingFade.opacity.value, inInclusiveRange(0.78, 0.87));

      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('返回'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 48));

      var returningForegroundFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      var returningBackgroundFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-old-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      var returningForegroundSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-cover'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      var returningBackgroundSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-outgoing-slide'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(
        returningForegroundFade.opacity.value,
        inInclusiveRange(0.52, 0.62),
      );
      expect(
        returningForegroundSlide.position.value.dx,
        inInclusiveRange(0.08, 0.11),
      );
      expect(
        returningBackgroundSlide.position.value.dx,
        inInclusiveRange(-0.11, -0.08),
      );
      expect(
        returningBackgroundFade.opacity.value,
        inInclusiveRange(0.0, 0.08),
      );

      await tester.pump(const Duration(milliseconds: 16));
      returningForegroundFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      returningBackgroundFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-old-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      returningForegroundSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: detail,
              matching: find.byKey(
                const ValueKey('independent-page-incoming-cover'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      returningBackgroundSlide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-outgoing-slide'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(
        returningForegroundFade.opacity.value,
        inInclusiveRange(0.22, 0.34),
      );
      expect(
        returningForegroundSlide.position.value.dx,
        inInclusiveRange(0.14, 0.16),
      );
      expect(
        returningBackgroundSlide.position.value.dx,
        inInclusiveRange(-0.09, -0.065),
      );
      expect(
        returningBackgroundFade.opacity.value,
        inInclusiveRange(0.15, 0.27),
      );

      await tester.pump(const Duration(milliseconds: 32));
      returningBackgroundFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: oldPage,
              matching: find.byKey(
                const ValueKey('independent-page-old-fade'),
                skipOffstage: false,
              ),
            )
            .first,
      );
      expect(
        returningBackgroundFade.opacity.value,
        inInclusiveRange(0.43, 0.55),
      );

      await tester.pumpAndSettle();
      expect(detail, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/pages/components/components_page.dart';
import 'package:flutter_design/src/pages/components/motion_showcase.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_multi_select_action_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/shared/widgets/showcase_section.dart';
import 'package:flutter_design/src/theme/app_page_transitions.dart';
import 'package:flutter_design/src/theme/app_theme.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  test(
    'independent page transition keeps the calibrated shared-axis contract',
    () {
      const transitions = AppIndependentPageTransitionsBuilder();
      expect(transitions.transitionDuration, const Duration(milliseconds: 260));
      expect(
        transitions.reverseTransitionDuration,
        const Duration(milliseconds: 300),
      );
      expect(appIndependentPageTranslationFraction, 0.16);
      expect(appIndependentPageOutgoingFadeCompletion, 0.58);
      expect(appIndependentPageIncomingFadeStart, 0.0);
      expect(appIndependentPageIncomingFadeCompletion, 0.85);
      expect(appIndependentPagePopForegroundMotionCompletion, 0.22);
      expect(appIndependentPagePopForegroundFadeCompletion, 0.26);
      expect(appIndependentPagePopBackgroundFadeStart, 0.15);
      expect(appIndependentPagePopBackgroundFadeCompletion, 1.0);
    },
  );

  testWidgets('independent page slide snaps text to physical pixels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 120);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            key: ValueKey('snapped-container'),
            width: 101,
            height: 20,
            child: AppPixelSnappedSlideTransition(
              position: AlwaysStoppedAnimation(Offset(0.005, 0)),
              child: SizedBox.expand(key: ValueKey('snapped-text-page')),
            ),
          ),
        ),
      ),
    );

    final left = tester
        .getTopLeft(find.byKey(const ValueKey('snapped-text-page')))
        .dx;
    final containerLeft = tester
        .getTopLeft(find.byKey(const ValueKey('snapped-container')))
        .dx;
    expect(left - containerLeft, closeTo(0.5, 0.001));
  });

  test('every current showcase section has an explicit usage standard', () {
    const titles = <String>[
      'Material 3 按钮层级',
      '选择、范围与输入',
      '独立可点击卡片',
      '页面级主操作',
      '自适应动作菜单',
      '官方 Material 改进弹窗',
      '定位与分区',
      '可操作选择列表',
      '固定底部批量操作',
      '动作区与可访问性',
      '自适应主导航',
      '侧边栏控件',
      '一级分类栏',
      '筛选标签栏',
      '页面标签栏',
      '第三级进入选择弹窗',
      '可调整主从布局',
      '独立滚动与滚动条阈值',
      '表面层级与标题所有权',
      '独立页面 Google Play 转场',
      '同路由内容替换',
      '列表淡入上移',
      '媒体淡入缩放',
      '局部状态与减少动态',
      '当前运行平台',
      'Windows 桌面规范',
      'Windows 尺寸令牌',
      'Android 移动规范',
      'Flutter / Rust 分层',
      '规范覆盖总览',
    ];
    for (final title in titles) {
      expect(
        ShowcaseUsageStandard.hasExplicit(title),
        isTrue,
        reason: '$title must declare its own usage standard',
      );
    }
  });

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
    tester.state<NavigatorState>(find.byType(Navigator).first).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: ComponentsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsPage), findsOneWidget);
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

  testWidgets('single-page menu and dialog demos remain interactive', (
    tester,
  ) async {
    await openComponents(tester, size: const Size(2560, 1440));
    await scrollComponentUntilVisible(
      tester,
      find.byKey(const ValueKey('action-menu-trigger')),
    );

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

    final adaptiveMenu = find.byType(AppAdaptiveActionMenu).first;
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
    expect(radius.topLeft, radius.bottomRight);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu-open')), findsNothing);
    expect(find.byType(ComponentsPage), findsOneWidget);

    await scrollComponentUntilVisible(
      tester,
      find.byKey(const ValueKey('material-dialog-trigger')),
    );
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

    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('创建')),
    );
    await tester.pump();
    expect(find.text('名称不能为空'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(ComponentsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single-page multi-select uses a bounded pinned-bar preview', (
    tester,
  ) async {
    await openComponents(tester);
    await scrollComponentUntilVisible(
      tester,
      find.byKey(const ValueKey('selectable-checkbox-1')),
    );
    expect(find.text('已选 0'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('selectable-checkbox-1')));
    await tester.pumpAndSettle();
    await scrollComponentUntilVisible(
      tester,
      find.byKey(const ValueKey('pinned-multi-select-layout')),
    );

    final layout = find.byKey(const ValueKey('pinned-multi-select-layout'));
    final pinnedBar = find.byKey(const ValueKey('pinned-multi-select-bar'));
    expect(find.text('已选 1'), findsOneWidget);
    expect(pinnedBar, findsOneWidget);
    expect(
      tester.getBottomRight(pinnedBar).dy,
      closeTo(tester.getBottomRight(layout).dy, 0.1),
    );

    final verticalScrollables = find.descendant(
      of: find.byType(ComponentsPage),
      matching: find.byType(Scrollable),
    );
    expect(verticalScrollables, findsWidgets);
    expect(componentList(), findsOneWidget);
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

  testWidgets('escape leaves the single-scroll component page in one step', (
    tester,
  ) async {
    await openComponents(tester);
    expect(componentList(), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(ControlCatalogPage), findsOneWidget);
    expect(find.byType(ComponentsPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('independent page push and pop keep shared-axis geometry', (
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
    await tester.pump(const Duration(milliseconds: 80));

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
        const ValueKey('independent-page-surface-underlay'),
        skipOffstage: false,
      ),
      findsWidgets,
    );

    final incomingSlide = tester.widget<AppPixelSnappedSlideTransition>(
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
    final outgoingSlide = tester.widget<AppPixelSnappedSlideTransition>(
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

    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));

    final returningForegroundSlide = tester
        .widget<AppPixelSnappedSlideTransition>(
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
    final returningBackgroundSlide = tester
        .widget<AppPixelSnappedSlideTransition>(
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
    expect(returningForegroundSlide.position.value.dx, greaterThan(0.07));
    expect(returningBackgroundSlide.position.value.dx, lessThan(-0.07));

    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('independent page fade gap keeps an opaque route surface', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        color: Colors.black,
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ).copyWith(scaffoldBackgroundColor: Colors.white),
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Builder(
            builder: (context) => Align(
              alignment: Alignment.bottomRight,
              child: FilledButton(
                key: const ValueKey('open-white-route'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(
                      backgroundColor: Colors.white,
                      body: SizedBox.expand(
                        key: ValueKey('white-detail-route'),
                      ),
                    ),
                  ),
                ),
                child: const Text('打开白页'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-white-route')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    final detail = find.byKey(
      const ValueKey('white-detail-route'),
      skipOffstage: false,
    );
    final oldPage = find.byKey(
      const ValueKey('open-white-route'),
      skipOffstage: false,
    );
    final incomingFade = tester.widget<FadeTransition>(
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
    expect(incomingFade.opacity.value, greaterThan(0.70));
    expect(outgoingFade.opacity.value, inInclusiveRange(0.08, 0.16));
    expect(
      incomingFade.opacity.value + outgoingFade.opacity.value,
      greaterThan(0.80),
    );

    final underlays = find.byKey(
      const ValueKey('independent-page-surface-underlay'),
      skipOffstage: false,
    );
    expect(underlays, findsWidgets);
    final surfaceBoxes = tester.widgetList<ColoredBox>(
      find.descendant(of: underlays, matching: find.byType(ColoredBox)),
    );
    expect(surfaceBoxes, isNotEmpty);
    for (final box in surfaceBoxes) {
      expect(box.color.a, 1.0);
      expect(box.color, Colors.white);
    }
    expect(tester.takeException(), isNull);
  });
}

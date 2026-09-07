import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/components/interaction_showcase.dart';
import 'package:flutter_design/src/pages/components/selection_showcase.dart';
import 'package:flutter_design/src/pages/components/showcase_list.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/shared/widgets/app_sidebar_layout.dart';
import 'package:flutter_design/src/shared/widgets/showcase_section.dart';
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
            child: SingleChildScrollView(
              key: const PageStorageKey('scoped-showcase-scroll'),
              child: ShowcaseScrollScope(embedded: true, child: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Finder scopedShowcaseScroll() =>
      find.byKey(const PageStorageKey('scoped-showcase-scroll'));

  Future<void> scrollComponentUntilVisible(
    WidgetTester tester,
    Finder target,
  ) async {
    await tester.ensureVisible(target);
    await tester.pump();
  }

  testWidgets(
    'left sidebar follows video calibrated geometry and custom paint',
    (tester) async {
      expect(appSidebarOpenDuration, const Duration(milliseconds: 192));
      expect(appSidebarCloseDuration, const Duration(milliseconds: 160));
      expect(appSidebarParallaxFactor, 0.5);
      expect(appSidebarViewportFraction, 0.28);
      expect(AppSidebarLayout.resolveSidebarWidth(1528), closeTo(427.84, 0.01));

      tester.view.physicalSize = const Size(900, 540);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var expanded = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: const Color(0xFF6750A4),
            brightness: Brightness.light,
          ),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AppSidebarLayout(
                expanded: expanded,
                header: Row(
                  children: [
                    const SizedBox(
                      key: ValueKey('sidebar-preview-back'),
                      width: 48,
                    ),
                    const Text('资料库', key: ValueKey('sidebar-preview-title')),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('sidebar-preview-toggle'),
                      onPressed: () => setState(() => expanded = !expanded),
                      icon: const Icon(Icons.menu_rounded),
                    ),
                  ],
                ),
                sidebar: const SizedBox.expand(),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('app-left-sidebar-custom-paint')),
        findsOneWidget,
      );

      final backBefore = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-preview-back')),
      );
      final titleBefore = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-preview-title')),
      );

      await tester.tap(find.byKey(const ValueKey('sidebar-preview-toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 96));

      final sidebarLayer = tester.widget<Transform>(
        find.byKey(const ValueKey('app-sidebar-motion-layer')),
      );
      final contentLayer = tester.widget<Transform>(
        find.byKey(const ValueKey('app-sidebar-content-motion-layer')),
      );
      expect(sidebarLayer.transform.getTranslation().x, lessThan(0));
      expect(contentLayer.transform.getTranslation().x, greaterThan(0));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('sidebar-preview-back'))),
        backBefore,
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('sidebar-preview-title'))),
        titleBefore,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('single-page menu and dialog demos remain interactive', (
    tester,
  ) async {
    await pumpShowcase(
      tester,
      const InteractionShowcase(mode: InteractionShowcaseMode.menus),
      size: const Size(2560, 1440),
    );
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
    expect(rootAnchor.clipBehavior, Clip.antiAlias);
    expect(AppActionMenuMetrics.submenuFlushOffset, Offset.zero);
    expect(AppActionMenuMetrics.screenEdgeInset, 8);

    expect(AppMenuLayer.closeTop(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu-open')), findsNothing);
    expect(find.byType(InteractionShowcase), findsOneWidget);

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

    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(InteractionShowcase), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single-page multi-select uses a bounded pinned-bar preview', (
    tester,
  ) async {
    await pumpShowcase(tester, const SelectionShowcase());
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
      of: find.byType(SelectionShowcase),
      matching: find.byType(Scrollable),
    );
    expect(verticalScrollables, findsWidgets);
    expect(scopedShowcaseScroll(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

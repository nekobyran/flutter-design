import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/package/app_detachable_session.dart';
import 'package:flutter_design/src/package/app_tabbed_workspace.dart';
import 'package:flutter_design/src/shared/widgets/app_acrylic_material.dart';
import 'package:flutter_design/src/shared/widgets/app_workspace_tab_bar.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  group('AppWorkspaceTabBar', () {
    late AppTabbedWorkspaceController<String> controller;

    setUp(() {
      controller = AppTabbedWorkspaceController<String>();
    });

    tearDown(() {
      controller.dispose();
    });

    Widget buildHarness({
      required AppTabbedWorkspaceController<String> controller,
      required VoidCallback onNewTab,
      Widget Function(BuildContext, AppWorkspaceTab<String>)? iconBuilder,
      String Function(AppWorkspaceTab<String>)? titleBuilder,
      ValueChanged<AppWorkspaceTab<String>>? onTearOff,
      double width = 800,
      double textScale = 1.0,
    }) {
      return MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 600),
              textScaler: TextScaler.linear(textScale),
            ),
            child: SizedBox(
              width: width,
              child: AppWorkspaceTabBar<String>(
                controller: controller,
                onNewTab: onNewTab,
                iconBuilder: iconBuilder,
                titleBuilder: titleBuilder,
                onTearOff: onTearOff,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('renders add button and triggers onNewTab when clicked', (
      tester,
    ) async {
      var newTabCalled = false;

      await tester.pumpWidget(
        buildHarness(
          controller: controller,
          onNewTab: () => newTabCalled = true,
        ),
      );
      await tester.pumpAndSettle();

      final addButton = find.byTooltip('新建标签');
      expect(addButton, findsOneWidget);

      await tester.tap(addButton);
      await tester.pumpAndSettle();
      expect(newTabCalled, isTrue);
    });

    testWidgets('renders tabs with icons, titles, and handles selection', (
      tester,
    ) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '文档一',
        sourceId: 'src-1',
        source: 'content-1',
      );
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-2'),
        sessionIdentity: const AppSessionIdentity('session-2'),
        title: '文档二',
        sourceId: 'src-2',
        source: 'content-2',
        select: false,
      );

      await tester.pumpWidget(
        buildHarness(
          controller: controller,
          onNewTab: () {},
          titleBuilder: (tab) => '【${tab.title}】',
          iconBuilder: (context, tab) =>
              const Icon(Icons.bookmark_border, size: 14),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('【文档一】'), findsOneWidget);
      expect(find.text('【文档二】'), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_border), findsNWidgets(2));

      // Check semantics
      final tab1Semantics = tester.getSemantics(find.text('【文档一】'));
      final tab2Semantics = tester.getSemantics(find.text('【文档二】'));
      expect(tab1Semantics.flagsCollection.isSelected, Tristate.isTrue);
      expect(tab2Semantics.flagsCollection.isSelected, isNot(Tristate.isTrue));

      // Tap tab 2 to switch selection
      await tester.tap(find.text('【文档二】'));
      await tester.pumpAndSettle();
      expect(
        controller.selectedTabIdentity,
        const AppWorkspaceTabIdentity('tab-2'),
      );
    });

    testWidgets('closes tab asynchronously and updates selection', (
      tester,
    ) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '第一页',
        sourceId: 'src-1',
        source: 'content-1',
      );
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-2'),
        sessionIdentity: const AppSessionIdentity('session-2'),
        title: '第二页',
        sourceId: 'src-2',
        source: 'content-2',
      );

      await tester.pumpWidget(
        buildHarness(controller: controller, onNewTab: () {}),
      );
      await tester.pumpAndSettle();

      final closeButtons = find.byTooltip('关闭标签');
      expect(closeButtons, findsNWidgets(2));

      // Close second tab
      await tester.tap(closeButtons.last);
      await tester.pumpAndSettle();

      expect(controller.tabs.length, 1);
      expect(
        controller.selectedTabIdentity,
        const AppWorkspaceTabIdentity('tab-1'),
      );
      expect(find.text('第二页'), findsNothing);
      expect(find.text('第一页'), findsOneWidget);
    });

    testWidgets('close button is not inside ReorderableDragStartListener', (
      tester,
    ) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '标签一',
        sourceId: 'src-1',
        source: 'content-1',
      );

      await tester.pumpWidget(
        buildHarness(controller: controller, onNewTab: () {}),
      );
      await tester.pumpAndSettle();

      final dragListener = find.byType(ReorderableDragStartListener);
      expect(dragListener, findsOneWidget);

      // Verify close button is NOT a descendant of the drag listener
      final closeInDrag = find.descendant(
        of: dragListener,
        matching: find.byTooltip('关闭标签'),
      );
      expect(closeInDrag, findsNothing);
    });

    testWidgets(
      'button geometries stay within bar height and remain clickable',
      (tester) async {
        var newTabClicked = false;
        controller.openTab(
          tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
          sessionIdentity: const AppSessionIdentity('session-1'),
          title: '测试按钮几何',
          sourceId: 'src-1',
          source: 'content-1',
        );

        await tester.pumpWidget(
          buildHarness(
            controller: controller,
            onNewTab: () => newTabClicked = true,
            onTearOff: (_) {},
          ),
        );
        await tester.pumpAndSettle();

        final barSize = tester.getSize(find.byType(AppWorkspaceTabBar<String>));
        expect(barSize.height, 40.0);

        final addBtn = find.byTooltip('新建标签');
        final closeBtn = find.byTooltip('关闭标签');
        final tearOffBtn = find.byTooltip('拆出新窗口');

        final addSize = tester.getSize(addBtn);
        final closeSize = tester.getSize(closeBtn);
        final tearOffSize = tester.getSize(tearOffBtn);

        // Buttons must not exceed the 40px bar height
        expect(addSize.height, lessThanOrEqualTo(barSize.height));
        expect(closeSize.height, lessThanOrEqualTo(barSize.height));
        expect(tearOffSize.height, lessThanOrEqualTo(barSize.height));

        // And must be cleanly clickable without hit-test clipping
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(newTabClicked, isTrue);

        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        expect(controller.tabs, isEmpty);
      },
    );

    testWidgets('shows tear-off button only when onTearOff is provided', (
      tester,
    ) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '可拆出标签',
        sourceId: 'src-1',
        source: 'content-1',
      );

      // Without onTearOff
      await tester.pumpWidget(
        buildHarness(controller: controller, onNewTab: () {}, onTearOff: null),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('拆出新窗口'), findsNothing);

      // With onTearOff
      AppWorkspaceTab<String>? tornOffTab;
      await tester.pumpWidget(
        buildHarness(
          controller: controller,
          onNewTab: () {},
          onTearOff: (tab) => tornOffTab = tab,
        ),
      );
      await tester.pumpAndSettle();

      final tearOffBtn = find.byTooltip('拆出新窗口');
      expect(tearOffBtn, findsOneWidget);

      await tester.tap(tearOffBtn);
      await tester.pumpAndSettle();
      expect(tornOffTab?.identity, const AppWorkspaceTabIdentity('tab-1'));
    });

    testWidgets(
      'supports reordering via interactive drag and controller state reflection',
      (tester) async {
        controller.openTab(
          tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
          sessionIdentity: const AppSessionIdentity('session-1'),
          title: 'A',
          sourceId: 'src-1',
          source: '1',
        );
        controller.openTab(
          tabIdentity: const AppWorkspaceTabIdentity('tab-2'),
          sessionIdentity: const AppSessionIdentity('session-2'),
          title: 'B',
          sourceId: 'src-2',
          source: '2',
        );

        await tester.pumpWidget(
          buildHarness(controller: controller, onNewTab: () {}),
        );
        await tester.pumpAndSettle();

        expect(controller.tabs[0].title, 'A');
        expect(controller.tabs[1].title, 'B');

        // Drag tab A text area past tab B to trigger onReorderItem
        final textA = find.text('A');
        final textB = find.text('B');
        expect(textA, findsOneWidget);
        expect(textB, findsOneWidget);

        final gesture = await tester.startGesture(tester.getCenter(textA));
        await tester.pump();
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        await gesture.moveBy(const Offset(180, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        // Verify controller order updated through onReorderItem
        expect(controller.tabs[0].title, 'B');
        expect(controller.tabs[1].title, 'A');

        // Verify tab selection still functions properly
        await tester.tap(find.text('A'));
        await tester.pumpAndSettle();
        expect(
          controller.selectedTabIdentity,
          const AppWorkspaceTabIdentity('tab-1'),
        );

        // Verify close button still works after reordering
        final closeButtons = find.byTooltip('关闭标签');
        expect(closeButtons, findsNWidgets(2));
        await tester.tap(closeButtons.first);
        await tester.pumpAndSettle();
        expect(controller.tabs.length, 1);
        expect(controller.tabs.first.title, 'A');
      },
    );

    testWidgets(
      'adapts to narrow 320 width viewport with add button fixed and hitTestable',
      (tester) async {
        var addClickedCount = 0;
        for (var i = 1; i <= 6; i++) {
          controller.openTab(
            tabIdentity: AppWorkspaceTabIdentity('tab-$i'),
            sessionIdentity: AppSessionIdentity('session-$i'),
            title: '超长网页标题-$i',
            sourceId: 'src-$i',
            source: '$i',
            select: i == 1,
          );
        }

        await tester.pumpWidget(
          buildHarness(
            controller: controller,
            onNewTab: () => addClickedCount++,
            width: 320,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(ReorderableListView), findsOneWidget);

        // Add button must be pinned outside ReorderableListView, visible, hitTestable, and clickable
        final addButton = find.byKey(
          const ValueKey('workspace-tab-bar-add-button'),
        );
        expect(addButton, findsOneWidget);
        expect(addButton.hitTestable(), findsOneWidget);

        await tester.tap(addButton);
        await tester.pumpAndSettle();
        expect(addClickedCount, 1);
      },
    );

    testWidgets('adapts to custom system text scale factor', (tester) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '大字号标签',
        sourceId: 'src-1',
        source: '1',
      );

      await tester.pumpWidget(
        buildHarness(controller: controller, onNewTab: () {}, textScale: 1.8),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final size = tester.getSize(find.byType(AppWorkspaceTabBar<String>));
      // Should be scaled larger than the default 40
      expect(size.height, greaterThan(40.0));
    });

    testWidgets('integrates with AppAcrylicMaterial scope', (tester) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '亚克力测试',
        sourceId: 'src-1',
        source: '1',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppAcrylicMaterial(
              visible: true,
              child: AppWorkspaceTabBar<String>(
                controller: controller,
                onNewTab: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('亚克力测试'), findsOneWidget);
    });

    testWidgets('applies AppSurfaceHierarchy selection colors', (tester) async {
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-1'),
        sessionIdentity: const AppSessionIdentity('session-1'),
        title: '高亮测试',
        sourceId: 'src-1',
        source: '1',
      );

      const customSelectionSurface = Color(0xFF225588);
      const customSelectionForeground = Color(0xFFFFFFFF);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            extensions: const [
              AppSurfaceHierarchy(
                navigationSurface: Color(0xFF101010),
                navigationOutline: Color(0xFF202020),
                navigationSelectionSurface: customSelectionSurface,
                navigationSelectionForeground: customSelectionForeground,
                overlaySurface: Color(0xFF181818),
                overlaySurfaceHigh: Color(0xFF242424),
              ),
            ],
          ),
          home: Scaffold(
            body: AppWorkspaceTabBar<String>(
              controller: controller,
              onNewTab: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final selectedContainer = tester.widget<Container>(
        find.byKey(const ValueKey('workspace-tab-tab-1')),
      );
      final decoration = selectedContainer.decoration as BoxDecoration;
      expect(decoration.color, customSelectionSurface);
    });
  });
}

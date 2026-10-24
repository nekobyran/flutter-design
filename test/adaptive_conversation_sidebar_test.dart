import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

const _chatItems = <AppConversationSidebarItem>[
  AppConversationSidebarItem(
    id: 'alpha',
    title: 'Alpha',
    subtitle: '最后消息',
    icon: Icons.person_rounded,
  ),
  AppConversationSidebarItem(id: 'beta', title: 'Beta', subtitle: '项目细节'),
];

Widget _detail(BuildContext context, AppConversationSidebarItem item) {
  return Center(key: ValueKey('detail-${item.id}'), child: Text(item.title));
}

void main() {
  testWidgets('chat variant is master-detail on wide screens', (tester) async {
    String selected = 'alpha';
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppAdaptiveConversationSidebar.chat(
            title: 'Chats',
            items: _chatItems,
            selectedId: selected,
            onSelected: (value) => setState(() => selected = value),
            detailBuilder: _detail,
            topActions: const [
              IconButton(onPressed: null, icon: Icon(Icons.add)),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-conversation-sidebar-list')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('detail-alpha')), findsOneWidget);
    final scheme = Theme.of(
      tester.element(find.byKey(const ValueKey('detail-alpha'))),
    ).colorScheme;
    expect(
      tester
          .widget<Material>(
            find.byKey(const ValueKey('app-conversation-master-surface')),
          )
          .color,
      scheme.surfaceContainerLow,
    );
    expect(
      tester
          .widget<Material>(
            find.byKey(const ValueKey('app-conversation-detail-surface')),
          )
          .color,
      scheme.surface,
    );
    await tester.tap(find.byKey(const ValueKey('app-conversation-item-beta')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
  });

  testWidgets('chat variant pushes independent detail on portrait', (
    tester,
  ) async {
    String selected = 'alpha';
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => AppAdaptiveConversationSidebar.chat(
            items: _chatItems,
            selectedId: selected,
            onSelected: (value) => setState(() => selected = value),
            detailBuilder: _detail,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('app-conversation-item-beta')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-page-header-auto-back')),
      findsOneWidget,
    );
  });

  testWidgets('project variant expands groups with optional icons', (
    tester,
  ) async {
    String selected = 'one';
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) =>
              AppAdaptiveConversationSidebar.project(
                title: 'Projects',
                groups: const [
                  AppConversationSidebarGroup(
                    id: 'g',
                    title: 'Group',
                    items: [
                      AppConversationSidebarItem(id: 'one', title: 'One'),
                      AppConversationSidebarItem(id: 'two', title: 'Two'),
                    ],
                  ),
                  AppConversationSidebarGroup(
                    id: 'h',
                    title: 'Other group',
                    items: [
                      AppConversationSidebarItem(id: 'three', title: 'Three'),
                    ],
                  ),
                ],
                selectedId: selected,
                onSelected: (value) => setState(() => selected = value),
                detailBuilder: _detail,
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('app-conversation-group-h')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('app-conversation-group-g')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsOneWidget,
    );
  });

  testWidgets('single project without titleOnly keeps group expansion', (
    tester,
  ) async {
    String selected = 'one';
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) =>
              AppAdaptiveConversationSidebar.project(
                title: 'Projects',
                groups: const [
                  AppConversationSidebarGroup(
                    id: 'g',
                    title: 'Group',
                    items: [
                      AppConversationSidebarItem(id: 'one', title: 'One'),
                      AppConversationSidebarItem(id: 'two', title: 'Two'),
                    ],
                  ),
                ],
                selectedId: selected,
                onSelected: (value) => setState(() => selected = value),
                detailBuilder: _detail,
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-conversation-group-g')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('app-conversation-group-g')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsOneWidget,
    );
  });

  for (final dpr in [1.0, 2.0]) {
    testWidgets('titleOnly desktop rows stay 28dp at DPR $dpr', (tester) async {
      String selected = 'alpha';
      tester.view.physicalSize = Size(1200 * dpr, 800 * dpr);
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.light,
        platform: TargetPlatform.windows,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: StatefulBuilder(
            builder: (context, setState) => AppAdaptiveConversationSidebar.chat(
              title: 'Chats',
              subtitle: 'Long header description',
              titleOnly: true,
              items: _chatItems,
              selectedId: selected,
              onSelected: (value) => setState(() => selected = value),
              detailBuilder: _detail,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Long header description'), findsNothing);
      expect(find.text('最后消息'), findsNothing);
      expect(find.text('项目细节'), findsNothing);
      expect(find.byType(CircleAvatar), findsNothing);
      expect(find.byIcon(Icons.person_rounded), findsNothing);
      expect(find.byIcon(Icons.chat_bubble_rounded), findsNothing);

      final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
      expect(tester.getSize(row).height, 28);
      final title = find.descendant(of: row, matching: find.text('Alpha'));
      final titleStyle = tester.widget<Text>(title).style;
      expect(titleStyle?.fontSize, 13);
      expect(titleStyle?.fontWeight, FontWeight.w600);
      final betaTitle = find.descendant(
        of: find.byKey(const ValueKey('app-conversation-item-beta')),
        matching: find.text('Beta'),
      );
      expect(tester.widget<Text>(betaTitle).style?.fontWeight, FontWeight.w400);

      await tester.tap(
        find.byKey(const ValueKey('app-conversation-item-beta')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('titleOnly desktop rows grow with system text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2.25)),
          child: child!,
        ),
        home: Scaffold(
          body: AppAdaptiveConversationSidebar.chat(
            titleOnly: true,
            items: _chatItems,
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
    expect(tester.getSize(row).height, greaterThan(28));
    expect(
      find.descendant(of: row, matching: find.text('Alpha')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('titleOnly mobile keeps its 60dp touch row', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
          platform: TargetPlatform.android,
        ),
        home: AppAdaptiveConversationSidebar.chat(
          titleOnly: true,
          items: _chatItems,
          selectedId: 'alpha',
          onSelected: (_) {},
          detailBuilder: _detail,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
    expect(tester.getSize(row).height, 60);
    expect(find.byType(CircleAvatar), findsNothing);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-alpha')), findsOneWidget);
    expect(find.text('最后消息'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-conversation-compact-detail-route')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('titleOnly single project lists items with the project title', (
    tester,
  ) async {
    String selected = 'one';
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: StatefulBuilder(
          builder: (context, setState) =>
              AppAdaptiveConversationSidebar.project(
                title: 'Workspace',
                subtitle: 'Long header description',
                titleOnly: true,
                groups: const [
                  AppConversationSidebarGroup(
                    id: 'p',
                    title: 'Project Alpha',
                    subtitle: 'Group description',
                    icon: Icons.folder_rounded,
                    items: [
                      AppConversationSidebarItem(
                        id: 'one',
                        title: 'One',
                        subtitle: 'First detail',
                        icon: Icons.description_rounded,
                      ),
                      AppConversationSidebarItem(
                        id: 'two',
                        title: 'Two',
                        subtitle: 'Second detail',
                      ),
                    ],
                  ),
                ],
                selectedId: selected,
                onSelected: (value) => setState(() => selected = value),
                detailBuilder: _detail,
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Project Alpha'), findsOneWidget);
    expect(find.text('Workspace'), findsNothing);
    expect(find.text('Long header description'), findsNothing);
    expect(find.text('Group description'), findsNothing);
    expect(find.text('First detail'), findsNothing);
    expect(find.text('Second detail'), findsNothing);
    expect(find.byIcon(Icons.folder_rounded), findsNothing);
    expect(find.byIcon(Icons.description_rounded), findsNothing);
    expect(
      find.byKey(const ValueKey('app-conversation-group-p')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('app-conversation-item-one')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('app-conversation-item-one')))
          .height,
      28,
    );

    await tester.tap(find.byKey(const ValueKey('app-conversation-item-two')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-two')), findsOneWidget);
    expect(selected, 'two');
    expect(tester.takeException(), isNull);
  });

  testWidgets('titleOnly keeps controlled multi-group expansion', (
    tester,
  ) async {
    String selected = 'one';
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: StatefulBuilder(
          builder: (context, setState) =>
              AppAdaptiveConversationSidebar.project(
                titleOnly: true,
                groups: const [
                  AppConversationSidebarGroup(
                    id: 'g',
                    title: 'Group',
                    subtitle: 'Group description',
                    icon: Icons.folder_rounded,
                    items: [
                      AppConversationSidebarItem(id: 'one', title: 'One'),
                    ],
                  ),
                  AppConversationSidebarGroup(
                    id: 'h',
                    title: 'Other group',
                    items: [
                      AppConversationSidebarItem(id: 'two', title: 'Two'),
                    ],
                  ),
                ],
                selectedId: selected,
                onSelected: (value) => setState(() => selected = value),
                detailBuilder: _detail,
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Group description'), findsNothing);
    expect(find.byIcon(Icons.folder_rounded), findsNothing);
    expect(
      find.byKey(const ValueKey('app-conversation-item-one')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('app-conversation-group-g')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-conversation-item-one')),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('app-conversation-item-one')))
          .height,
      28,
    );
  });

  for (final routeCase in const [
    (name: 'wide', size: Size(1200, 800), platform: TargetPlatform.windows),
    (name: 'compact', size: Size(430, 900), platform: TargetPlatform.android),
  ]) {
    testWidgets(
      'conversation master auto back returns from ${routeCase.name} route',
      (tester) async {
        tester.view.physicalSize = routeCase.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Widget sidebar() => AppAdaptiveConversationSidebar.chat(
          items: _chatItems,
          selectedId: 'alpha',
          onSelected: (_) {},
          detailBuilder: _detail,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(
              seedColor: const Color(0xFF6750A4),
              brightness: Brightness.light,
              platform: routeCase.platform,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: sidebar(),
                floatingActionButton: FloatingActionButton(
                  key: const ValueKey('open-conversation-route'),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(body: sidebar()),
                    ),
                  ),
                  child: const Icon(Icons.open_in_new_rounded),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('app-pane-header-auto-back')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey('open-conversation-route')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('app-pane-header-auto-back')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('app-pane-header-auto-back')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('app-pane-header-auto-back')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('open-conversation-route')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final variant in AppConversationSidebarVariant.values) {
    Widget conversation() {
      Widget detail(BuildContext context, AppConversationSidebarItem item) =>
          const Center(
            child: Material(
              key: ValueKey('conversation-opaque-message'),
              color: Color(0xFF233445),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('Message'),
              ),
            ),
          );

      if (variant == AppConversationSidebarVariant.chat) {
        return AppAdaptiveConversationSidebar.chat(
          items: _chatItems,
          selectedId: 'alpha',
          onSelected: (_) {},
          detailBuilder: detail,
        );
      }
      return AppAdaptiveConversationSidebar.project(
        groups: const [
          AppConversationSidebarGroup(
            id: 'project',
            title: 'Project',
            initiallyExpanded: true,
            items: _chatItems,
          ),
        ],
        selectedId: 'alpha',
        onSelected: (_) {},
        detailBuilder: detail,
      );
    }

    testWidgets(
      '$variant wide navigation reveals acrylic while detail and message stay opaque',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final theme = AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
          transparentWindow: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) =>
                AppAcrylicMaterial(visible: true, child: child!),
            home: Scaffold(
              body: AppAcrylicSurface(
                key: const ValueKey('conversation-root-material'),
                opaqueColor: theme.colorScheme.surface,
                child: conversation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final root = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byKey(const ValueKey('conversation-root-material')),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        final master = tester.widget<Material>(
          find.byKey(const ValueKey('app-conversation-master-surface')),
        );
        final detailPane = tester.widget<Material>(
          find.byKey(const ValueKey('app-conversation-detail-surface')),
        );
        final navigationColor = theme
            .extension<AppSurfaceHierarchy>()!
            .navigationSurface;
        expect(root.color, Colors.transparent);
        expect(master.color, navigationColor);
        expect(master.color!.a, lessThan(1));
        expect(detailPane.color, theme.colorScheme.surface);
        expect(detailPane.color!.a, 1);
        expect(
          tester
              .widget<Material>(
                find.byKey(const ValueKey('conversation-opaque-message')),
              )
              .color,
          const Color(0xFF233445),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '$variant compact navigation reveals acrylic while detail stays opaque',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final theme = AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
          transparentWindow: true,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) =>
                AppAcrylicMaterial(visible: true, child: child!),
            home: Scaffold(body: conversation()),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<Material>(
                find.byKey(
                  const ValueKey('app-conversation-compact-master-surface'),
                ),
              )
              .color,
          theme.extension<AppSurfaceHierarchy>()!.navigationSurface,
        );
        await tester.tap(
          find.byKey(const ValueKey('app-conversation-item-beta')),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<Scaffold>(
                find.byKey(
                  const ValueKey('app-conversation-compact-detail-route'),
                ),
              )
              .backgroundColor,
          theme.colorScheme.surface,
        );
        expect(
          tester
              .widget<Material>(
                find.byKey(const ValueKey('conversation-opaque-message')),
              )
              .color,
          const Color(0xFF233445),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('conversation navigation stays opaque before acrylic is live', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.dark,
      transparentWindow: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        builder: (context, child) =>
            AppAcrylicMaterial(visible: false, child: child!),
        home: Scaffold(
          body: AppAdaptiveConversationSidebar.chat(
            items: _chatItems,
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final master = tester.widget<Material>(
      find.byKey(const ValueKey('app-conversation-master-surface')),
    );
    final detail = tester.widget<Material>(
      find.byKey(const ValueKey('app-conversation-detail-surface')),
    );
    final navigationToken = theme
        .extension<AppSurfaceHierarchy>()!
        .navigationSurface;
    expect(master.color, navigationToken.withValues(alpha: 1));
    expect(master.color!.a, 1);
    expect(detail.color, theme.colorScheme.surface);
    expect(detail.color!.a, 1);
  });

  testWidgets('page header implies back only for nested pages', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              const AppPageHeader(title: 'Root'),
              FilledButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const Scaffold(body: AppPageHeader(title: 'Nested')),
                  ),
                ),
                child: const Text('Open'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-page-header-auto-back')),
      findsNothing,
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-page-header-auto-back')),
      findsOneWidget,
    );
  });

  testWidgets('mobile page header shares the acrylic workspace underlay', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        builder: (context, child) =>
            AppAcrylicMaterial(visible: true, child: child!),
        home: const Scaffold(body: AppPageHeader(title: 'Workspace')),
      ),
    );
    await tester.pump();
    final fill = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(AppPageHeader),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(fill.color, Colors.transparent);
  });

  group('conversation row actions', () {
    Widget host(
      Widget sidebar, {
      TargetPlatform platform = TargetPlatform.windows,
    }) {
      return MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
          platform: platform,
        ),
        home: Scaffold(body: sidebar),
      );
    }

    testWidgets('custom leading and trailing replace the default avatar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        host(
          AppAdaptiveConversationSidebar.chat(
            items: const [
              AppConversationSidebarItem(
                id: 'alpha',
                title: 'Alpha',
                subtitle: '最后消息',
                icon: Icons.person_rounded,
                leading: SizedBox(
                  key: ValueKey('custom-leading'),
                  width: 40,
                  height: 40,
                  child: Placeholder(),
                ),
                trailing: Text('12:30', key: ValueKey('custom-trailing')),
              ),
            ],
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
      expect(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('custom-leading')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('custom-trailing')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byType(CircleAvatar)),
        findsNothing,
      );
      expect(
        find.descendant(of: row, matching: find.text('12:30')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('row menu runs the shared action callback', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var pinned = 0;

      await tester.pumpWidget(
        host(
          AppAdaptiveConversationSidebar.chat(
            items: [
              AppConversationSidebarItem(
                id: 'alpha',
                title: 'Alpha',
                subtitle: '最后消息',
                actions: [
                  AppConversationSidebarAction(
                    icon: Icons.push_pin_outlined,
                    label: '置顶',
                    onPressed: () => pinned++,
                  ),
                ],
              ),
            ],
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('app-conversation-actions-alpha')),
      );
      await tester.pumpAndSettle();
      expect(find.text('置顶'), findsWidgets);

      await tester.tap(find.text('置顶').last);
      await tester.pumpAndSettle();
      expect(pinned, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mobile swipe pane runs the same action callback', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var markedRead = 0;

      await tester.pumpWidget(
        host(
          AppAdaptiveConversationSidebar.chat(
            items: [
              AppConversationSidebarItem(
                id: 'alpha',
                title: 'Alpha',
                subtitle: '最后消息',
                actions: [
                  AppConversationSidebarAction(
                    icon: Icons.mark_chat_read_outlined,
                    label: '标为已读',
                    onPressed: () => markedRead++,
                  ),
                ],
              ),
            ],
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
          platform: TargetPlatform.android,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Slidable), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('app-conversation-item-alpha')),
        const Offset(-240, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('标为已读'), findsWidgets);

      await tester.tap(find.text('标为已读').last);
      await tester.pumpAndSettle();
      expect(markedRead, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('disabled rows keep their actions unreachable', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var selections = 0;
      var deleted = 0;

      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => AppAdaptiveConversationSidebar.chat(
              items: [
                AppConversationSidebarItem(
                  id: 'alpha',
                  title: 'Alpha',
                  enabled: false,
                  actions: [
                    AppConversationSidebarAction(
                      icon: Icons.delete_outline,
                      label: '删除',
                      destructive: true,
                      onPressed: () => deleted++,
                    ),
                  ],
                ),
              ],
              selectedId: 'alpha',
              onSelected: (_) => setState(() => selections++),
              detailBuilder: _detail,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
      expect(find.byType(Slidable), findsNothing);
      expect(
        find.byKey(const ValueKey('app-conversation-actions-alpha')),
        findsNothing,
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(selections, 0);
      await tester.tap(row, buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(find.text('删除'), findsNothing);
      expect(deleted, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'titleOnly rows keep compact metrics while actions stay usable',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var pinned = 0;

        await tester.pumpWidget(
          host(
            AppAdaptiveConversationSidebar.chat(
              titleOnly: true,
              items: [
                AppConversationSidebarItem(
                  id: 'alpha',
                  title: 'Alpha',
                  subtitle: '最后消息',
                  leading: const SizedBox(
                    key: ValueKey('custom-leading'),
                    width: 40,
                    height: 40,
                  ),
                  trailing: const Text('12:30'),
                  actions: [
                    AppConversationSidebarAction(
                      icon: Icons.push_pin_outlined,
                      label: '置顶',
                      onPressed: () => pinned++,
                    ),
                  ],
                ),
              ],
              selectedId: 'alpha',
              onSelected: (_) {},
              detailBuilder: _detail,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
        expect(tester.getSize(row).height, 28);
        expect(find.byType(Slidable), findsOneWidget);
        expect(
          find.byKey(const ValueKey('app-conversation-actions-alpha')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: row,
            matching: find.byKey(const ValueKey('custom-leading')),
          ),
          findsNothing,
        );
        expect(find.text('12:30'), findsNothing);

        await tester.tap(row, buttons: kSecondaryMouseButton);
        await tester.pumpAndSettle();
        expect(find.text('置顶'), findsWidgets);
        await tester.tap(find.text('置顶').last);
        await tester.pumpAndSettle();
        expect(pinned, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'titleOnly rows open the action menu from the keyboard and run it',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var pinned = 0;

        await tester.pumpWidget(
          host(
            AppAdaptiveConversationSidebar.chat(
              titleOnly: true,
              items: [
                AppConversationSidebarItem(
                  id: 'alpha',
                  title: 'Alpha',
                  actions: [
                    AppConversationSidebarAction(
                      icon: Icons.push_pin_outlined,
                      label: '置顶',
                      onPressed: () => pinned++,
                    ),
                  ],
                ),
              ],
              selectedId: 'alpha',
              onSelected: (_) {},
              detailBuilder: _detail,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final row = find.byKey(const ValueKey('app-conversation-item-alpha'));
        expect(tester.getSize(row).height, 28);
        // The row InkWell owns focus; the shortcut lives on that same path.
        Focus.of(
          tester.element(
            find.descendant(of: row, matching: find.text('Alpha')),
          ),
        ).requestFocus();
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.f10);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();

        expect(find.text('置顶'), findsWidgets);
        await tester.tap(find.text('置顶').last);
        await tester.pumpAndSettle();
        expect(pinned, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('compact detail keeps its header by default', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        host(
          AppAdaptiveConversationSidebar.chat(
            items: _chatItems,
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
          platform: TargetPlatform.android,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('app-conversation-item-beta')),
      );
      await tester.pumpAndSettle();

      final route = find.byKey(
        const ValueKey('app-conversation-compact-detail-route'),
      );
      expect(route, findsOneWidget);
      expect(
        find.descendant(of: route, matching: find.byType(AppPageHeader)),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'compact detail hides its header when showCompactHeader is off',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          host(
            AppAdaptiveConversationSidebar.chat(
              showCompactHeader: false,
              items: _chatItems,
              selectedId: 'alpha',
              onSelected: (_) {},
              detailBuilder: _detail,
            ),
            platform: TargetPlatform.android,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('app-conversation-item-beta')),
        );
        await tester.pumpAndSettle();

        final route = find.byKey(
          const ValueKey('app-conversation-compact-detail-route'),
        );
        expect(route, findsOneWidget);
        expect(
          find.descendant(of: route, matching: find.byType(AppPageHeader)),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('wide master-detail ignores showCompactHeader', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var selected = 'alpha';

      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => AppAdaptiveConversationSidebar.chat(
              showCompactHeader: false,
              items: _chatItems,
              selectedId: selected,
              onSelected: (value) => setState(() => selected = value),
              detailBuilder: _detail,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('detail-alpha')), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('app-conversation-item-beta')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('app-conversation-compact-detail-route')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('project compact detail honours showCompactHeader', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        host(
          AppAdaptiveConversationSidebar.project(
            showCompactHeader: false,
            groups: const [
              AppConversationSidebarGroup(
                id: 'project',
                title: 'Project',
                initiallyExpanded: true,
                items: _chatItems,
              ),
            ],
            selectedId: 'alpha',
            onSelected: (_) {},
            detailBuilder: _detail,
          ),
          platform: TargetPlatform.android,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('app-conversation-item-beta')),
      );
      await tester.pumpAndSettle();

      final route = find.byKey(
        const ValueKey('app-conversation-compact-detail-route'),
      );
      expect(route, findsOneWidget);
      expect(
        find.descendant(of: route, matching: find.byType(AppPageHeader)),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('detail-beta')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

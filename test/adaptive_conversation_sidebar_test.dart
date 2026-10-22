import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_acrylic_material.dart';
import 'package:flutter_design/src/shared/widgets/app_adaptive_conversation_sidebar.dart';
import 'package:flutter_design/src/shared/widgets/app_page_header.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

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
    await tester.tap(find.byKey(const ValueKey('app-conversation-group-g')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-conversation-item-two')),
      findsOneWidget,
    );
  });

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
}

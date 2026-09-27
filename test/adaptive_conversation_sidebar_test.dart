import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_adaptive_conversation_sidebar.dart';
import 'package:flutter_design/src/shared/widgets/app_page_header.dart';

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
}

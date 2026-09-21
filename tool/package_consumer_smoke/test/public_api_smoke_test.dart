import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
import 'package:flutter_test/flutter_test.dart';

class _Browser implements AppFileBrowserPlatform {
  const _Browser();

  @override
  Future<String> initialDirectory() async => '/';

  @override
  Future<List<AppFileEntry>> listDirectory(String path) async => const [];

  @override
  String? parentDirectory(String path) => null;

  @override
  Future<List<String>> rootDirectories() async => const <String>['/'];
}

class _OpenWith implements AppOpenWithPlatform {
  const _OpenWith();

  @override
  Future<void> openWith(String path, AppOpenWithEntry handler) async {}

  @override
  Future<List<AppOpenWithEntry>> queryHandlers(String path) async => const [];
}

void main() {
  test('public barrels expose UI and workspace contracts', () {
    final theme = FdTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );
    expect(theme.useMaterial3, isTrue);
    const filter = AppFileFilter(label: 'Images', extensions: ['png']);
    expect(filter.accepts('a.PNG'), isTrue);

    final session = FdBasicTabSession(id: 'tab-a');
    addTearDown(session.dispose);
    final tab = FdWorkspaceTab(
      id: 'tab-a',
      title: 'A',
      session: session,
      builder: (_, __) => const SizedBox.shrink(),
    );
    final controller = FdTabController(tabs: <FdWorkspaceTab>[tab]);
    addTearDown(controller.dispose);
    expect(controller.selectedTab, same(tab));
    expect(controller.tabs.single.session, same(session));
  });

  testWidgets('public widgets compile with reduced motion and injected platforms', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: FdTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: _SmokeBody()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AppCategoryBar), findsOneWidget);
    expect(find.byType(AppFilePickerButton), findsOneWidget);
    expect(find.byType(AppMoreWaysToOpenButton), findsOneWidget);
    expect(find.byType(AppContentPageSwitcher), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _SmokeBody extends StatelessWidget {
  const _SmokeBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        AppCategoryBar(
          labels: const <String>['One', 'Two'],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
        AppFilePickerButton(
          browser: const _Browser(),
          onChanged: (_) {},
        ),
        AppMoreWaysToOpenButton(
          path: '/tmp/file.txt',
          platform: const _OpenWith(),
        ),
        const Expanded(
          child: AppContentPageSwitcher(
            child: Center(child: Text('Public consumer')),
          ),
        ),
      ],
    );
  }
}

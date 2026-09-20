import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Browser implements AppFileBrowserPlatform {
  @override
  Future<String> initialDirectory() async => '/root';

  @override
  Future<List<AppFileEntry>> listDirectory(String path) async => const [];

  @override
  String? parentDirectory(String path) => null;

  @override
  Future<List<String>> rootDirectories() async => const ['/root'];
}

final class _OpenWith implements AppOpenWithPlatform {
  @override
  Future<void> openWith(String path, AppOpenWithEntry handler) async {}

  @override
  Future<List<AppOpenWithEntry>> queryHandlers(String path) async => const [];
}

void main() {
  testWidgets('public barrel builds packaged app-owned controls', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const AppPageHeader(title: 'Header'),
              AppCategoryBar(
                labels: const ['A', 'B'],
                selectedIndex: 0,
                onSelected: (_) {},
              ),
              AppFilePickerButton(
                browser: _Browser(),
                onChanged: (_) {},
              ),
              AppMoreWaysToOpenButton(
                path: '/tmp/example.txt',
                platform: _OpenWith(),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(AppPageHeader), findsOneWidget);
    expect(find.byType(AppCategoryBar), findsOneWidget);
    expect(find.byType(AppFilePickerButton), findsOneWidget);
    expect(find.byType(AppMoreWaysToOpenButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multi-select paging jumps when reduced motion is requested', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 200),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: AppAdaptiveMultiSelectActionBar(
              selectedCount: 1,
              totalCount: 12,
              onToggleSelectAll: () {},
              platform: TargetPlatform.android,
              actions: List<AppMultiSelectAction>.generate(
                12,
                (index) => AppMultiSelectAction(
                  label: 'Action $index',
                  icon: Icons.star_outline,
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final next = find.byTooltip('更多操作');
    expect(next, findsOneWidget);

    final scrollView = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    final controller = scrollView.controller!;
    final before = controller.offset;

    await tester.tap(next);

    expect(controller.offset, greaterThan(before));
    expect(controller.position.isScrollingNotifier.value, isFalse);
  });

  testWidgets('file picker dialog uses backdrop semantic surface', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: FdTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
          surfaceMode: FdSurfaceMode.backdrop,
        ),
        home: Scaffold(
          body: AppFilePickerButton(
            browser: _Browser(),
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppFilePickerButton));
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.byKey(const ValueKey('app-file-picker-dialog')),
    );
    expect(material.color?.a, lessThan(1.0));
  });

  testWidgets('open-with dialog uses backdrop semantic surface', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: FdTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
          surfaceMode: FdSurfaceMode.backdrop,
        ),
        home: Scaffold(
          body: AppMoreWaysToOpenButton(
            path: '/tmp/example.txt',
            platform: _OpenWith(),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(AppMoreWaysToOpenButton));
    await tester.pumpAndSettle();

    final material = tester.widget<Material>(
      find.byKey(const ValueKey('app-open-with-dialog')),
    );
    expect(material.color?.a, lessThan(1.0));
  });

  testWidgets('category bar disables motion when reduced motion is requested', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(800, 600),
            disableAnimations: true,
          ),
          child: _ReducedMotionCategoryBar(),
        ),
      ),
    );

    final tabBar = tester.widget<TabBar>(
      find.byKey(const ValueKey('app-category-tab-bar')),
    );
    expect(tabBar.controller?.animationDuration, Duration.zero);
  });
}

class _ReducedMotionCategoryBar extends StatelessWidget {
  const _ReducedMotionCategoryBar();

  @override
  Widget build(BuildContext context) {
    return AppCategoryBar(
      labels: const ['A', 'B'],
      selectedIndex: 0,
      onSelected: (_) {},
    );
  }
}

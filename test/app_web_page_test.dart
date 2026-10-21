import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/package/app_tabbed_workspace.dart';
import 'package:flutter_design/src/package/app_web_page_controller.dart';
import 'package:flutter_design/src/shared/widgets/app_web_page.dart';
import 'package:flutter_design/src/shared/widgets/app_workspace_tab_bar.dart';

final class _FakeWebHandle implements AppWebViewControllerHandle {
  int goBackCount = 0;
  int goForwardCount = 0;
  int reloadCount = 0;
  final List<Uri> loadedUrls = [];
  bool canBack = false;
  bool canForward = false;

  @override
  Future<void> goBack() async => goBackCount++;

  @override
  Future<void> goForward() async => goForwardCount++;

  @override
  Future<void> reload() async => reloadCount++;

  @override
  Future<void> loadUrl(Uri url) async => loadedUrls.add(url);

  @override
  Future<bool> canGoBack() async => canBack;

  @override
  Future<bool> canGoForward() async => canForward;
}

Widget _testWebViewBuilder(
  BuildContext context,
  AppWorkspaceTab<AppWebTabState> tab,
  AppWebPageController controller,
) {
  if (tab.source.handle == null) {
    tab.source.attachHandle(_FakeWebHandle());
  }
  return ColoredBox(
    key: ValueKey('fake_view_${tab.identity.value}'),
    color: Colors.white,
    child: Center(
      child: Text(
        'FakeWebView: ${tab.source.url}',
        textDirection: TextDirection.ltr,
      ),
    ),
  );
}

void main() {
  group('AppWebPageController', () {
    test('initializes with default homeUrl and one tab', () {
      final controller = AppWebPageController();

      expect(controller.homeUrl, Uri.parse('https://example.org'));
      expect(controller.tabs.length, 1);
      expect(controller.activeTab, isNotNull);
      expect(controller.currentUrl, Uri.parse('https://example.org'));
      expect(controller.currentTitle, '新标签页');
      expect(controller.canGoBack, isFalse);
      expect(controller.canGoForward, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.isFavorite, isFalse);

      controller.dispose();
    });

    test('manages multi-tab open, select, reorder and close', () async {
      final controller = AppWebPageController();

      final tab2 = controller.openNewTab(
        url: Uri.parse('https://flutter.dev'),
        title: 'Flutter',
      );

      expect(controller.tabs.length, 2);
      expect(controller.activeTab?.identity, tab2.identity);
      expect(controller.currentUrl, Uri.parse('https://flutter.dev'));
      expect(controller.currentTitle, 'Flutter');

      final tab1Identity = controller.tabs.first.identity;
      controller.selectTab(tab1Identity);
      expect(controller.activeTab?.identity, tab1Identity);
      expect(controller.currentUrl, Uri.parse('https://example.org'));

      // Reorder
      controller.reorderTab(tab2.identity, 0);
      expect(controller.tabs.first.identity, tab2.identity);

      // Close
      final closed = await controller.requestCloseTab(tab2.identity);
      expect(closed, isTrue);
      expect(controller.tabs.length, 1);
      expect(controller.activeTab?.identity, tab1Identity);

      controller.dispose();
    });

    test('favorites are authoritative per URL and survive navigation', () {
      Uri? reportedUrl;
      bool? reportedFav;

      final controller = AppWebPageController(
        onFavoriteChanged: (url, fav) {
          reportedUrl = url;
          reportedFav = fav;
        },
      );

      final urlA = Uri.parse('https://example.org');
      final urlB = Uri.parse('https://flutter.dev');

      expect(controller.isFavorite, isFalse);

      // Favorite urlA
      controller.toggleFavorite();
      expect(controller.isFavorite, isTrue);
      expect(controller.isFavoriteFor(urlA), isTrue);
      expect(reportedUrl, urlA);
      expect(reportedFav, isTrue);

      // Navigate to urlB -> isFavorite must become false
      controller.activeTabState?.markLoadStart(urlB);
      expect(controller.currentUrl, urlB);
      expect(controller.isFavorite, isFalse);

      // Favorite urlB
      controller.setFavorite(urlB, true);
      expect(controller.isFavorite, isTrue);
      expect(controller.isFavoriteFor(urlA), isTrue);
      expect(controller.isFavoriteFor(urlB), isTrue);

      // Navigate back to urlA -> isFavorite must be true
      controller.activeTabState?.markLoadStart(urlA);
      expect(controller.isFavorite, isTrue);

      controller.dispose();
    });

    test('tab state transitions clear errors and favicons properly', () {
      final controller = AppWebPageController();
      final state = controller.activeTabState!;

      state.setError('连接失败');
      expect(state.errorMessage, '连接失败');
      expect(state.isLoading, isFalse);

      state.updateFavicon(Uri.parse('https://example.org/favicon.png'));
      expect(state.faviconUri, Uri.parse('https://example.org/favicon.png'));

      // Navigation reset clears favicon and error
      state.markLoadStart(Uri.parse('https://dart.dev'));
      expect(state.isLoading, isTrue);
      expect(state.progress, 0.0);
      expect(state.faviconUri, isNull);
      expect(state.errorMessage, isNull);

      state.updateProgress(0.5);
      expect(state.progress, 0.5);

      state.markLoadStop(Uri.parse('https://dart.dev'));
      expect(state.isLoading, isFalse);
      expect(state.progress, 1.0);

      controller.dispose();
    });

    test(
      'closing tab disposes state and late async callbacks safely no-op',
      () async {
        final controller = AppWebPageController();
        final tab2 = controller.openNewTab(url: Uri.parse('https://test.com'));
        final state2 = tab2.source;

        var notifiedAfterDispose = false;
        state2.addListener(() {
          if (state2.isDisposed) {
            notifiedAfterDispose = true;
          }
        });

        // Close tab2
        final closed = await controller.requestCloseTab(tab2.identity);
        expect(closed, isTrue);
        expect(state2.isDisposed, isTrue);

        // Late async calls should safely no-op without exception or listener notifications
        state2.markLoadStart(Uri.parse('https://late.com'));
        state2.markLoadStop(Uri.parse('https://late.com'));
        state2.updateUrl(Uri.parse('https://late.com'));
        state2.updateTitle('Late Title');
        state2.updateFavicon(Uri.parse('https://late.com/fav.png'));
        state2.updateProgress(0.9);
        state2.updateHistory(canGoBack: true, canGoForward: true);
        state2.setError('Late error');
        state2.clearError();
        await state2.loadUrl(Uri.parse('https://late.com'));
        await state2.goBack();
        await state2.goForward();
        await state2.reload();

        expect(notifiedAfterDispose, isFalse);
        expect(state2.errorMessage, isNull);

        controller.dispose();
      },
    );
  });

  group('AppWebPage Widget', () {
    testWidgets(
      'renders mobile layout with top bar, center title, and bottom address bar',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final controller = AppWebPageController();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: AppWebPage(
              controller: controller,
              webViewBuilder: _testWebViewBuilder,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify top navigation controls
        expect(find.byTooltip('后退'), findsOneWidget);
        expect(find.byTooltip('前进'), findsOneWidget);
        expect(find.byTooltip('主页'), findsOneWidget);
        expect(find.byTooltip('刷新'), findsOneWidget);
        expect(find.byTooltip('收藏'), findsOneWidget);
        expect(find.byTooltip('更多'), findsOneWidget);
        expect(find.text('新标签页'), findsOneWidget);

        // Verify fake web view mounted
        expect(find.text('FakeWebView: https://example.org'), findsOneWidget);

        // Verify bottom URL address bar
        expect(find.byType(TextField), findsOneWidget);
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller?.text, 'https://example.org');

        controller.dispose();
      },
    );

    testWidgets(
      'mobile 320dp narrow layout with large text does not overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final controller = AppWebPageController();

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(1.5),
              ),
              child: AppWebPage(
                controller: controller,
                webViewBuilder: _testWebViewBuilder,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Expect no RenderFlex overflow error
        expect(tester.takeException(), isNull);
        expect(find.byTooltip('后退'), findsOneWidget);
        expect(find.byTooltip('收藏'), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);

        controller.dispose();
      },
    );

    testWidgets('renders desktop layout with tab bar and integrated toolbar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = AppWebPageController();

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.windows),
          home: AppWebPage(
            controller: controller,
            webViewBuilder: _testWebViewBuilder,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify AppWorkspaceTabBar is present on desktop
      expect(find.byType(AppWorkspaceTabBar<AppWebTabState>), findsOneWidget);
      expect(find.text('新标签页'), findsWidgets);

      // Click "+" to open new tab
      await tester.tap(find.byTooltip('新建标签'));
      await tester.pumpAndSettle();

      expect(controller.tabs.length, 2);

      controller.dispose();
    });

    testWidgets('switches and reorders tabs without recreating mounted state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = AppWebPageController();
      controller.openNewTab(
        url: Uri.parse('https://flutter.dev'),
        title: 'Flutter Page',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.windows),
          home: AppWebPage(
            controller: controller,
            webViewBuilder: (context, tab, controller) =>
                _LifetimeView(key: ValueKey('lifetime-${tab.identity.value}')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Both tab views exist (one active, one offstage).
      expect(
        find.byKey(const ValueKey('lifetime-web_tab_1'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('lifetime-web_tab_2'), skipOffstage: false),
        findsOneWidget,
      );

      // Active tab is tab 2
      final firstState = tester.state(
        find.byKey(const ValueKey('lifetime-web_tab_1'), skipOffstage: false),
      );
      final secondState = tester.state(
        find.byKey(const ValueKey('lifetime-web_tab_2'), skipOffstage: false),
      );
      expect(controller.activeTab?.title, 'Flutter Page');

      // Switch to tab 1
      controller.selectTab(controller.tabs.first.identity);
      await tester.pumpAndSettle();

      expect(controller.activeTab?.title, '新标签页');
      // Both tab views remain mounted
      expect(
        find.byKey(const ValueKey('lifetime-web_tab_1'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('lifetime-web_tab_2'), skipOffstage: false),
        findsOneWidget,
      );

      controller.reorderTab(controller.tabs.last.identity, 0);
      await tester.pumpAndSettle();
      expect(
        tester.state(
          find.byKey(const ValueKey('lifetime-web_tab_1'), skipOffstage: false),
        ),
        same(firstState),
      );
      expect(
        tester.state(
          find.byKey(const ValueKey('lifetime-web_tab_2'), skipOffstage: false),
        ),
        same(secondState),
      );
      controller.dispose();
    });

    testWidgets(
      'switching between desktop and mobile does not recreate webview state',
      (tester) async {
        final controller = AppWebPageController();
        _FakeWebHandle? initialHandle;

        Widget builder(
          BuildContext ctx,
          AppWorkspaceTab<AppWebTabState> tab,
          AppWebPageController ctrl,
        ) {
          if (tab.source.handle == null) {
            initialHandle = _FakeWebHandle();
            tab.source.attachHandle(initialHandle!);
          }
          return KeyedSubtree(
            key: const ValueKey('retained_fake_view'),
            child: Text(
              'URL: ${tab.source.url}',
              textDirection: TextDirection.ltr,
            ),
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.windows),
            home: AppWebPage(controller: controller, webViewBuilder: builder),
          ),
        );
        await tester.pumpAndSettle();

        expect(initialHandle, isNotNull);
        expect(find.byType(AppWorkspaceTabBar<AppWebTabState>), findsOneWidget);

        // Switch to mobile layout
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.android),
            home: AppWebPage(controller: controller, webViewBuilder: builder),
          ),
        );
        await tester.pumpAndSettle();

        // TabBar is gone in mobile layout
        expect(find.byType(AppWorkspaceTabBar<AppWebTabState>), findsNothing);
        // But the attached engine handle is identical and retained
        expect(
          identical(controller.activeTabState?.handle, initialHandle),
          isTrue,
        );

        controller.dispose();
      },
    );

    testWidgets(
      'updating AppWebPage with new controller does not throw LateInitializationError',
      (tester) async {
        final c1 = AppWebPageController(
          homeUrl: Uri.parse('https://first.org'),
        );
        final c2 = AppWebPageController(
          homeUrl: Uri.parse('https://second.org'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: AppWebPage(
              controller: c1,
              webViewBuilder: _testWebViewBuilder,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('FakeWebView: https://first.org'), findsOneWidget);

        // Rebuild with c2
        await tester.pumpWidget(
          MaterialApp(
            home: AppWebPage(
              controller: c2,
              webViewBuilder: _testWebViewBuilder,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('FakeWebView: https://second.org'), findsOneWidget);

        // Rebuild with null controller
        await tester.pumpWidget(
          const MaterialApp(
            home: AppWebPage(webViewBuilder: _testWebViewBuilder),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        c1.dispose();
        c2.dispose();
      },
    );

    testWidgets('system back consumes webview history before popping route', (
      tester,
    ) async {
      final controller = AppWebPageController();
      final fakeHandle = _FakeWebHandle();
      controller.activeTabState?.attachHandle(fakeHandle);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppWebPage(
              controller: controller,
              webViewBuilder: (ctx, tab, ctrl) {
                return Text(
                  'Web: ${tab.source.url}',
                  textDirection: TextDirection.ltr,
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // When canGoBack is true, back button consumes history
      fakeHandle.canBack = true;
      controller.activeTabState?.updateHistory(
        canGoBack: true,
        canGoForward: false,
      );
      await tester.pumpAndSettle();

      final backButton = find.byTooltip('后退');
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();

      expect(fakeHandle.goBackCount, 1);

      controller.dispose();
    });

    testWidgets('displays error overlay in stack and clicking reload retries', (
      tester,
    ) async {
      final controller = AppWebPageController();
      final fakeHandle = _FakeWebHandle();

      await tester.pumpWidget(
        MaterialApp(
          home: AppWebPage(
            controller: controller,
            webViewBuilder: (ctx, tab, ctrl) {
              tab.source.attachHandle(fakeHandle);
              return const Text(
                'Web Content',
                textDirection: TextDirection.ltr,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Web Content'), findsOneWidget);

      // Inject error
      controller.activeTabState?.setError('网络连接超时');
      await tester.pumpAndSettle();

      // Error overlay is visible
      expect(find.text('网络连接超时'), findsOneWidget);
      expect(find.text('重新加载'), findsOneWidget);
      // Underlying webview is still present in stack
      expect(find.text('Web Content'), findsOneWidget);

      // Tap '重新加载'
      await tester.tap(find.text('重新加载'));
      await tester.pumpAndSettle();

      expect(fakeHandle.reloadCount, 1);

      controller.dispose();
    });

    testWidgets('submitting address bar navigates active tab', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = AppWebPageController();

      await tester.pumpWidget(
        MaterialApp(
          home: AppWebPage(
            controller: controller,
            webViewBuilder: _testWebViewBuilder,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'https://dart.dev');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(controller.currentUrl, Uri.parse('https://dart.dev'));

      controller.dispose();
    });

    testWidgets('action menu displays required options and opens new tab', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = AppWebPageController();

      await tester.pumpWidget(
        MaterialApp(
          home: AppWebPage(
            controller: controller,
            webViewBuilder: _testWebViewBuilder,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open menu
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();

      expect(find.text('新建标签'), findsOneWidget);
      expect(find.text('复制链接'), findsOneWidget);
      expect(find.text('在浏览器中打开'), findsOneWidget);
      expect(find.text('关闭当前标签'), findsOneWidget);
      expect(find.text('退出页面'), findsOneWidget);

      // Tap '新建标签'
      await tester.tap(find.text('新建标签'));
      await tester.pumpAndSettle();

      expect(controller.tabs.length, 2);

      controller.dispose();
    });
  });
}

class _LifetimeView extends StatefulWidget {
  const _LifetimeView({super.key});

  @override
  State<_LifetimeView> createState() => _LifetimeViewState();
}

class _LifetimeViewState extends State<_LifetimeView> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

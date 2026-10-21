import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Valid 1x1 PNG bytes for serving /favicon.ico to the embedded WebView.
const List<int> _probePngBytes = <int>[
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1f,
  0x15,
  0xc4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x01,
  0x73,
  0x52,
  0x47,
  0x42,
  0x00,
  0xae,
  0xce,
  0x1c,
  0xe9,
  0x00,
  0x00,
  0x00,
  0x04,
  0x67,
  0x41,
  0x4d,
  0x41,
  0x00,
  0x00,
  0xb1,
  0x8f,
  0x0b,
  0xfc,
  0x61,
  0x05,
  0x00,
  0x00,
  0x00,
  0x09,
  0x70,
  0x48,
  0x59,
  0x73,
  0x00,
  0x00,
  0x0e,
  0xc3,
  0x00,
  0x00,
  0x0e,
  0xc3,
  0x01,
  0xc7,
  0x6f,
  0xa8,
  0x64,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x44,
  0x41,
  0x54,
  0x18,
  0x57,
  0x63,
  0x50,
  0x58,
  0x90,
  0xf0,
  0x1f,
  0x00,
  0x04,
  0x24,
  0x02,
  0x20,
  0x5d,
  0xb8,
  0x18,
  0x96,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4e,
  0x44,
  0xae,
  0x42,
  0x60,
  0x82,
];

/// Advances real Flutter frames while yielding to the underlying asynchronous event
/// loop, allowing platform channels and background IO to complete.
Future<void> _pumpNativeFrames(WidgetTester tester, int frames) async {
  for (var frame = 0; frame < frames; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 16)),
    );
  }
}

/// Periodically pumps frames until [condition] returns true or [timeout] expires.
Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 20),
  Duration step = const Duration(milliseconds: 50),
  String Function()? diagnostics,
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TimeoutException(
        'Condition not satisfied within $timeout. ${diagnostics?.call() ?? ''}',
      );
    }
    await tester.pump(step);
    await tester.runAsync(() => Future<void>.delayed(step));
  }
  await tester.pump();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  final evidenceDir =
      Platform.environment['FLUTTER_TEST_OUTPUTS_DIR'] ??
      Platform.environment['FLUTTER_DESIGN_EVIDENCE_DIR'] ??
      'build';

  binding.allTestsPassed.future.then((passed) async {
    final resultFile = File('$evidenceDir/web_page_native_result.txt');
    await resultFile.parent.create(recursive: true);
    await resultFile.writeAsString(passed ? 'PASS' : 'FAIL');
  });

  testWidgets('Windows AppWebPage native Profile integration test suite', (
    tester,
  ) async {
    expect(Platform.isWindows, isTrue);
    final semantics = tester.ensureSemantics();
    // IntegrationTest keeps the real IME by default. This suite deliberately
    // drives Flutter's text input protocol for deterministic address submission.
    tester.testTextInput.register();
    try {
      // Note: Use the real Windows runner viewport directly without overriding
      // physicalSize or devicePixelRatio.

      var documentRequestCount = 0;
      var faviconRequestCount = 0;
      var totalRequestCount = 0;

      // Phase 1: Start local loopback HTTP server fixture.
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() async => await server.close(force: true));

      server.listen((HttpRequest request) async {
        totalRequestCount++;
        final path = request.uri.path;
        final secFetchDest = request.headers.value('Sec-Fetch-Dest');
        final isDocument = secFetchDest == 'document';

        if (path == '/favicon.ico') {
          faviconRequestCount++;
          request.response.headers.contentType = ContentType('image', 'png');
          request.response.add(_probePngBytes);
          await request.response.close();
        } else if (path == '/two') {
          if (isDocument) {
            documentRequestCount++;
          }
          request.response.headers.contentType = ContentType.html;
          request.response.write('''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Web Fixture Two</title>
  <link rel="icon" type="image/png" href="/favicon.ico">
</head>
<body>
  <h1>Web Fixture Two</h1>
  <a id="link-home" href="/">Back to Home</a>
  <p>Page Two Content</p>
</body>
</html>''');
          await request.response.close();
        } else {
          if (isDocument) {
            documentRequestCount++;
          }
          request.response.headers.contentType = ContentType.html;
          request.response.write('''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Web Fixture Home</title>
  <link rel="icon" type="image/png" href="/favicon.ico">
</head>
<body>
  <h1>Web Fixture Home</h1>
  <input id="draft" value="initial" />
  <a id="link-two" href="/two">To Two</a>
  <p>Home Content</p>
</body>
</html>''');
          await request.response.close();
        }
      });

      final homeUrl = Uri.parse('http://127.0.0.1:${server.port}/');
      final twoUrl = Uri.parse('http://127.0.0.1:${server.port}/two');

      // Phase 2: Launch desktop MaterialApp shell hosting AppWebPage.
      final controller = AppWebPageController(homeUrl: homeUrl);
      addTearDown(() {
        if (!controller.workspaceController.isDisposed) {
          controller.dispose();
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: const Color(0xFF6750A4),
            brightness: Brightness.light,
            platform: TargetPlatform.windows,
          ),
          home: AppWebPage(controller: controller, homeUrl: homeUrl),
        ),
      );

      // Phase 3: Verify initial load, URL, title, favicon readiness, and history navigation.
      await binding.watchPerformance(() async {
        await _pumpUntil(
          tester,
          () => controller.currentTitle == 'Web Fixture Home',
          diagnostics: () =>
              'title=${controller.currentTitle}; '
              'handle=${controller.activeTabState?.handle != null}; '
              'error=${controller.activeTabState?.errorMessage}; '
              'requests=$totalRequestCount; '
              'visible=${tester.widgetList<Text>(find.byType(Text)).map((text) => text.data).join(' | ')}',
        );
        await _pumpUntil(
          tester,
          () => controller.activeTabState?.faviconUri != null,
        );
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_initial_load');

      expect(controller.currentUrl, homeUrl);
      expect(controller.currentTitle, 'Web Fixture Home');
      expect(controller.activeTabState?.faviconUri, isNotNull);
      expect(controller.activeTabState?.faviconUri?.path, '/favicon.ico');
      expect(controller.canGoBack, isFalse);
      expect(controller.canGoForward, isFalse);

      // Navigate to page two
      await binding.watchPerformance(() async {
        await controller.loadUrl(twoUrl);
        await _pumpUntil(
          tester,
          () => controller.currentTitle == 'Web Fixture Two',
        );
        await _pumpUntil(tester, () => controller.canGoBack);
      }, reportKey: 'web_page_navigate_forward');

      expect(controller.currentUrl, twoUrl);
      expect(controller.currentTitle, 'Web Fixture Two');
      expect(controller.canGoBack, isTrue);
      expect(controller.canGoForward, isFalse);

      // History back
      await binding.watchPerformance(() async {
        await controller.goBack();
        await _pumpUntil(
          tester,
          () => controller.currentTitle == 'Web Fixture Home',
        );
        await _pumpUntil(tester, () => controller.canGoForward);
      }, reportKey: 'web_page_history_back');

      expect(controller.currentUrl, homeUrl);
      expect(controller.currentTitle, 'Web Fixture Home');
      expect(controller.canGoBack, isFalse);
      expect(controller.canGoForward, isTrue);

      // History forward
      await binding.watchPerformance(() async {
        await controller.goForward();
        await _pumpUntil(
          tester,
          () => controller.currentTitle == 'Web Fixture Two',
        );
        await _pumpUntil(tester, () => controller.canGoBack);
      }, reportKey: 'web_page_history_forward');

      expect(controller.currentUrl, twoUrl);
      expect(controller.currentTitle, 'Web Fixture Two');
      expect(controller.canGoBack, isTrue);
      expect(controller.canGoForward, isFalse);

      // Reload
      await binding.watchPerformance(() async {
        await controller.reload();
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_reload');

      expect(controller.currentUrl, twoUrl);
      expect(controller.currentTitle, 'Web Fixture Two');

      // Phase 4: Multi-tab support, favicon readiness, and handle retention without reload.
      final tab1 = controller.tabs.first;
      final tab1Identity = tab1.identity;
      final tab1Handle = tab1.source.handle;
      expect(tab1Handle, isNotNull);

      AppWorkspaceTab<AppWebTabState>? tab2;
      await binding.watchPerformance(() async {
        tab2 = controller.openNewTab(url: homeUrl, title: 'Web Tab 2');
        await _pumpUntil(tester, () => controller.tabs.length == 2);
        await _pumpUntil(tester, () => tab2!.source.handle != null);
        await _pumpUntil(
          tester,
          () => tab2!.source.title == 'Web Fixture Home',
        );
        await _pumpUntil(tester, () => tab2!.source.faviconUri != null);
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_open_second_tab');

      expect(controller.tabs.length, 2);
      expect(controller.activeTab?.identity, tab2!.identity);
      final tab2Handle = tab2!.source.handle;
      expect(tab2Handle, isNotNull);
      expect(tab2!.source.faviconUri, isNotNull);
      expect(tab2!.source.faviconUri?.path, '/favicon.ico');

      // Verify initial document requests occurred (> 0) and record baseline
      expect(documentRequestCount, greaterThan(0));
      final initialDocumentRequests = documentRequestCount;
      final baselineDocumentRequests = documentRequestCount;
      final initialFaviconRequests = faviconRequestCount;

      // Switch tab back to tab 1
      await binding.watchPerformance(() async {
        controller.selectTab(tab1Identity);
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_switch_tab');

      expect(controller.activeTab?.identity, tab1Identity);
      expect(identical(tab1.source.handle, tab1Handle), isTrue);
      expect(tab1.source.isDisposed, isFalse);
      // Selection must not trigger document reload
      expect(documentRequestCount, baselineDocumentRequests);

      // Reorder tabs: tab 2 becomes first, tab 1 becomes second
      await binding.watchPerformance(() async {
        controller.reorderTab(tab2!.identity, 0);
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_reorder_tab');

      expect(controller.tabs.first.identity, tab2!.identity);
      expect(controller.tabs.last.identity, tab1Identity);
      final tab1HandleRetained = identical(tab1.source.handle, tab1Handle);
      final tab2HandleRetained = identical(tab2!.source.handle, tab2Handle);
      // Engine handles must remain identical without reload
      expect(tab1HandleRetained, isTrue);
      expect(tab2HandleRetained, isTrue);
      expect(tab1.source.isDisposed, isFalse);
      expect(tab2!.source.isDisposed, isFalse);
      // Reordering must not trigger document reload
      expect(documentRequestCount, baselineDocumentRequests);

      final postReorderDocumentRequests = documentRequestCount;

      // Phase 5: UI interaction (address bar input, back/forward/refresh, bookmark, menu).
      // Verify desktop AppWorkspaceTabBar is present
      expect(find.byType(AppWorkspaceTabBar<AppWebTabState>), findsOneWidget);

      // Address bar navigation
      final addressBarFinder = find.byType(TextField);
      expect(addressBarFinder, findsOneWidget);
      await binding.watchPerformance(() async {
        await tester.enterText(addressBarFinder, homeUrl.toString());
        await tester.testTextInput.receiveAction(TextInputAction.go);
        await _pumpUntil(
          tester,
          () =>
              controller.currentUrl == homeUrl &&
              controller.currentTitle == 'Web Fixture Home' &&
              !controller.isLoading,
        );
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'web_page_address_bar_submit');
      expect(controller.currentUrl, homeUrl);

      // Toolbar Back Button
      await controller.loadUrl(twoUrl);
      await _pumpUntil(
        tester,
        () => controller.currentTitle == 'Web Fixture Two',
      );
      await _pumpUntil(tester, () => controller.canGoBack);

      final backButtonFinder = find.byTooltip('后退');
      expect(backButtonFinder, findsOneWidget);
      await tester.tap(backButtonFinder);
      await _pumpUntil(
        tester,
        () =>
            controller.currentUrl == homeUrl &&
            controller.currentTitle == 'Web Fixture Home' &&
            controller.canGoForward &&
            !controller.isLoading,
      );
      expect(controller.currentUrl, homeUrl);

      // Toolbar Forward Button
      final forwardButtonFinder = find.byTooltip('前进');
      expect(forwardButtonFinder, findsOneWidget);
      await tester.tap(forwardButtonFinder);
      await _pumpUntil(
        tester,
        () =>
            controller.currentUrl == twoUrl &&
            controller.currentTitle == 'Web Fixture Two' &&
            !controller.isLoading,
      );
      expect(controller.currentUrl, twoUrl);

      // Toolbar Refresh Button
      final refreshButtonFinder = find.byTooltip('刷新');
      expect(refreshButtonFinder, findsOneWidget);
      await tester.tap(refreshButtonFinder);
      await _pumpNativeFrames(tester, 16);

      // Bookmark / Favorite Button
      final favoriteButtonFinder = find.byTooltip('收藏');
      expect(favoriteButtonFinder, findsOneWidget);
      expect(controller.isFavorite, isFalse);
      await tester.tap(favoriteButtonFinder);
      await _pumpNativeFrames(tester, 8);
      expect(controller.isFavorite, isTrue);
      expect(controller.isFavoriteFor(controller.currentUrl!), isTrue);

      // Untoggle Favorite
      await tester.tap(favoriteButtonFinder);
      await _pumpNativeFrames(tester, 8);
      expect(controller.isFavorite, isFalse);

      // Action Menu Interaction
      final moreButtonFinder = find.byTooltip('更多');
      expect(moreButtonFinder, findsOneWidget);
      await tester.tap(moreButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text('新建标签'), findsOneWidget);
      expect(find.text('复制链接'), findsOneWidget);
      expect(find.text('在浏览器中打开'), findsOneWidget);
      expect(find.text('关闭当前标签'), findsOneWidget);
      expect(find.text('退出页面'), findsOneWidget);

      // Tap '新建标签' from the menu
      final tabCountBeforeMenuAdd = controller.tabs.length;
      await tester.tap(find.text('新建标签'));
      await _pumpNativeFrames(tester, 16);
      expect(controller.tabs.length, tabCountBeforeMenuAdd + 1);

      // Phase 6: Tab closure cleanup and controller disposal.
      final tabToClose = controller.tabs.last;
      final stateToClose = tabToClose.source;
      expect(stateToClose.isDisposed, isFalse);

      final closeSuccess = await controller.requestCloseTab(
        tabToClose.identity,
      );
      await _pumpNativeFrames(tester, 16);
      expect(closeSuccess, isTrue);
      expect(stateToClose.isDisposed, isTrue);
      expect(stateToClose.handle, isNull);

      final remainingTabs = List.of(controller.tabs);
      controller.dispose();
      for (final tab in remainingTabs) {
        expect(tab.source.isDisposed, isTrue);
        expect(tab.source.handle, isNull);
      }

      // Phase 7: Collect verification data and emit evidence artifact.
      binding.reportData ??= <String, dynamic>{};
      final summary = <String, dynamic>{
        'test_suite': 'web_page_native_windows',
        'platform': Platform.operatingSystem,
        'target_platform': 'windows',
        'mode': 'profile',
        'timestamp': DateTime.now().toIso8601String(),
        'fixture_server_port': server.port,
        'tab_retention': <String, dynamic>{
          'total_server_requests': totalRequestCount,
          'initial_document_requests': initialDocumentRequests,
          'baseline_document_requests': baselineDocumentRequests,
          'post_reorder_document_requests': postReorderDocumentRequests,
          'document_requests_growth':
              postReorderDocumentRequests - baselineDocumentRequests,
          'no_navigation_reload_on_reorder':
              postReorderDocumentRequests == baselineDocumentRequests,
          'initial_favicon_requests': initialFaviconRequests,
          'tab1_engine_handle_identity_preserved': tab1HandleRetained,
          'tab2_engine_handle_identity_preserved': tab2HandleRetained,
        },
        'verifications': <String, dynamic>{
          'real_url_and_title_navigation': true,
          'favicon_loaded_and_verified': true,
          'history_back_forward_reload': true,
          'multi_tab_creation_and_switching': true,
          'tab_reorder_preserves_engine_handle_without_reload': true,
          'address_bar_text_submission': true,
          'toolbar_navigation_buttons': true,
          'bookmark_favorite_toggle': true,
          'action_menu_entries_and_new_tab': true,
          'tab_closure_cleanup': true,
          'controller_disposal': true,
        },
        'result': 'PASS',
      };
      binding.reportData!['web_page_native_summary'] = summary;

      final evidenceFile = File('$evidenceDir/web_page_native_windows.json');
      await evidenceFile.parent.create(recursive: true);
      await evidenceFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(binding.reportData),
      );

      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
      tester.testTextInput.unregister();
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/platform/app_open_with_platform.dart';
import 'package:flutter_design/src/shared/widgets/app_open_with.dart';

final class _FakeOpenWithPlatform implements AppOpenWithPlatform {
  final handlers = const [
    AppOpenWithEntry(id: 'reader', label: '阅读器', detail: 'example.reader'),
    AppOpenWithEntry(id: 'editor', label: '编辑器', detail: 'example.editor'),
  ];

  int queryCount = 0;
  String? openedPath;
  AppOpenWithEntry? openedHandler;

  @override
  Future<List<AppOpenWithEntry>> queryHandlers(String path) async {
    queryCount += 1;
    return handlers;
  }

  @override
  Future<void> openWith(String path, AppOpenWithEntry handler) async {
    openedPath = path;
    openedHandler = handler;
  }
}

void main() {
  testWidgets('more ways uses the app-owned chooser and explicit handler', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final platform = _FakeOpenWithPlatform();
    const path = '/tmp/example.txt';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppMoreWaysToOpenButton(path: path, platform: platform),
          ),
        ),
      ),
    );

    await tester.tap(find.text('更多方式打开'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(platform.queryCount, 1);
    expect(find.byKey(const ValueKey('app-open-with-dialog')), findsOneWidget);
    expect(find.text('阅读器'), findsOneWidget);
    expect(find.text('编辑器'), findsOneWidget);

    await tester.tap(find.text('编辑器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(platform.openedPath, path);
    expect(platform.openedHandler?.id, 'editor');
    expect(tester.takeException(), isNull);
  });
}

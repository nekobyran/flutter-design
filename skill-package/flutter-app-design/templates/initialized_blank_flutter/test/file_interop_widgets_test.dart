import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/shared/platform/app_file_picker_platform.dart';
import 'package:initialized_blank_flutter/src/shared/platform/app_open_with_platform.dart';
import 'package:initialized_blank_flutter/src/shared/widgets/app_file_picker.dart';
import 'package:initialized_blank_flutter/src/shared/widgets/app_open_with.dart';

class _FakeFileBrowserPlatform implements AppFileBrowserPlatform {
  @override
  Future<String> initialDirectory() async => '/demo';

  @override
  Future<List<String>> rootDirectories() async => const ['/demo'];

  @override
  Future<List<AppFileEntry>> listDirectory(String path) async => const [
    AppFileEntry(
      path: '/demo/example.txt',
      name: 'example.txt',
      isDirectory: false,
      size: 12,
    ),
  ];

  @override
  String? parentDirectory(String path) => null;
}

class _FakeOpenWithPlatform implements AppOpenWithPlatform {
  final handlers = const <AppOpenWithEntry>[
    AppOpenWithEntry(id: 'editor', label: '编辑器', detail: 'example.editor'),
    AppOpenWithEntry(id: 'viewer', label: '查看器', detail: 'example.viewer'),
  ];

  String? openedPath;
  AppOpenWithEntry? openedHandler;

  @override
  Future<List<AppOpenWithEntry>> queryHandlers(String path) async => handlers;

  @override
  Future<void> openWith(String path, AppOpenWithEntry handler) async {
    openedPath = path;
    openedHandler = handler;
  }
}

void main() {
  testWidgets('AppFilePickerButton uses the app-owned file browser', (
    tester,
  ) async {
    AppFileEntry? received;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppFilePickerButton(
            onChanged: (value) => received = value,
            browser: _FakeFileBrowserPlatform(),
          ),
        ),
      ),
    );

    await tester.tap(find.text('选择文件'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-file-picker-dialog')),
      findsOneWidget,
    );
    expect(find.text('example.txt'), findsOneWidget);

    await tester.tap(find.text('example.txt'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('app-file-picker-select')));
    await tester.pumpAndSettle();

    expect(received?.path, '/demo/example.txt');
  });

  testWidgets('AppMoreWaysToOpenButton uses the app-owned handler window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final platform = _FakeOpenWithPlatform();
    const path = '/demo/example.txt';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppMoreWaysToOpenButton(path: path, platform: platform),
        ),
      ),
    );

    await tester.tap(find.text('更多方式打开'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('app-open-with-dialog')), findsOneWidget);
    expect(find.byKey(const ValueKey('app-open-with-file')), findsOneWidget);
    expect(find.text('example.txt'), findsOneWidget);
    expect(find.text(path), findsOneWidget);
    expect(find.text('编辑器'), findsOneWidget);
    expect(find.text('查看器'), findsOneWidget);

    await tester.tap(find.text('编辑器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(platform.openedPath, path);
    expect(platform.openedHandler?.id, 'editor');
  });
}

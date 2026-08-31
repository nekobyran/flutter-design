import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/platform/app_file_picker_platform.dart';
import 'package:flutter_design/src/shared/widgets/app_file_picker.dart';

final class _FakeFileBrowserPlatform implements AppFileBrowserPlatform {
  final Map<String, List<AppFileEntry>> directories = const {
    '/root': [
      AppFileEntry(path: '/root/docs', name: 'docs', isDirectory: true),
      AppFileEntry(
        path: '/root/readme.md',
        name: 'readme.md',
        isDirectory: false,
        size: 256,
      ),
    ],
    '/root/docs': [
      AppFileEntry(
        path: '/root/docs/example.txt',
        name: 'example.txt',
        isDirectory: false,
        size: 1024,
      ),
    ],
  };

  final List<String> listedPaths = [];

  @override
  Future<String> initialDirectory() async => '/root';

  @override
  Future<List<String>> rootDirectories() async => const ['/root'];

  @override
  Future<List<AppFileEntry>> listDirectory(String path) async {
    listedPaths.add(path);
    return directories[path] ?? const [];
  }

  @override
  String? parentDirectory(String path) => path == '/root/docs' ? '/root' : null;
}

void main() {
  testWidgets('file picker browses and selects inside the app-owned window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final browser = _FakeFileBrowserPlatform();
    AppFileEntry? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Center(
              child: SizedBox(
                width: 420,
                child: AppFilePickerButton(
                  browser: browser,
                  value: selected,
                  filters: const [
                    AppFileFilter(label: '文本', extensions: ['txt', 'md']),
                  ],
                  onChanged: (file) => setState(() => selected = file),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('未选择文件'), findsOneWidget);
    await tester.tap(find.text('选择文件'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-file-picker-dialog')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-file-picker-root-menu')),
      findsOneWidget,
    );
    expect(find.text('docs'), findsOneWidget);
    expect(find.text('readme.md'), findsOneWidget);
    expect(browser.listedPaths, ['/root']);

    await tester.tap(find.text('docs'));
    await tester.pumpAndSettle();
    expect(browser.listedPaths, ['/root', '/root/docs']);
    expect(find.text('example.txt'), findsOneWidget);

    await tester.tap(find.text('example.txt'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('app-file-picker-select')));
    await tester.pumpAndSettle();

    expect(selected?.path, '/root/docs/example.txt');
    expect(find.text('example.txt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/platform/app_open_with_platform.dart';
import 'package:flutter_design/src/shared/widgets/app_responsive_grid.dart';
import 'package:flutter_design/src/shared/widgets/app_open_with.dart';

/// Long, two-line Chinese labels plus details, matching the handler set the
/// Windows shell bridge really returns instead of short placeholder names.
final _representativeHandlers = <AppOpenWithEntry>[
  const AppOpenWithEntry(
    id: 'photos',
    label: 'Windows 照片查看器 2026 专业版',
    detail: 'Microsoft.Windows.Photos',
  ),
  const AppOpenWithEntry(
    id: 'paint',
    label: '画图 3D 预览版',
    detail: 'Microsoft.MSPaint',
  ),
  const AppOpenWithEntry(
    id: 'edge',
    label: 'Microsoft Edge 浏览器',
    detail: 'Microsoft.Edge',
  ),
  const AppOpenWithEntry(
    id: 'notepad',
    label: '记事本',
    detail: 'Microsoft.Notepad',
  ),
  const AppOpenWithEntry(
    id: 'vscode',
    label: 'Visual Studio Code 代码编辑器',
    detail: 'Microsoft.VSCode',
  ),
  const AppOpenWithEntry(
    id: 'zip',
    label: '7-Zip 文件管理器',
    detail: 'IgorPavlov.7-Zip',
  ),
  const AppOpenWithEntry(
    id: 'vlc',
    label: 'VLC 媒体播放器 2026',
    detail: 'VideoLAN.VLC',
  ),
  const AppOpenWithEntry(
    id: 'acrobat',
    label: 'Adobe Acrobat 阅读器',
    detail: 'Adobe.Acrobat',
  ),
  const AppOpenWithEntry(
    id: 'sublime',
    label: 'Sublime Text 编辑器',
    detail: 'SublimeHQ.Sublime',
  ),
];

final _defaultHandlers = <AppOpenWithEntry>[
  AppOpenWithEntry(
    id: 'reader',
    label: '阅读器',
    detail: 'example.reader',
    icon: AppOpenWithIcon(
      rgba: Uint8List.fromList(<int>[255, 0, 0, 255]),
      width: 1,
      height: 1,
    ),
  ),
  const AppOpenWithEntry(id: 'editor', label: '编辑器', detail: 'example.editor'),
];

final class _FakeOpenWithPlatform implements AppOpenWithPlatform {
  _FakeOpenWithPlatform({List<AppOpenWithEntry>? handlers})
    : handlers = handlers ?? _defaultHandlers;

  final List<AppOpenWithEntry> handlers;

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

/// Opens the app-owned chooser and reports the column count the shared
/// [AppResponsiveGrid] resolved for the dialog it was handed. The root is
/// rebuilt from scratch on every call so a dialog left open by a previous
/// measurement cannot leak into the next one.
Future<int> _openChooserAndReadColumns(
  WidgetTester tester, {
  required Size size,
  required TargetPlatform platform,
  double textScaler = 1,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: platform),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScaler)),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: AppMoreWaysToOpenButton(
            path: '/tmp/季度报告 2026.txt',
            platform: _FakeOpenWithPlatform(handlers: _representativeHandlers),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('更多方式打开'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump();

  expect(
    find.byKey(const ValueKey('app-open-with-handler-grid')),
    findsOneWidget,
  );
  expect(find.byType(AppResponsiveGrid), findsOneWidget);
  final grid = tester.widget<GridView>(find.byType(GridView));
  final delegate =
      grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
  return delegate.crossAxisCount;
}

void main() {
  test('platform icon messages keep validated RGBA dimensions', () {
    final entry = AppOpenWithEntry.fromPlatformMessage(<Object?, Object?>{
      'id': 'reader',
      'label': '阅读器',
      'detail': 'example.reader',
      'icon': <Object?, Object?>{
        'rgba': Uint8List.fromList(<int>[255, 0, 0, 255]),
        'width': 1,
        'height': 1,
      },
    });

    expect(entry.icon?.width, 1);
    expect(entry.icon?.height, 1);
    expect(entry.icon?.rgba, <int>[255, 0, 0, 255]);
    expect(
      () => AppOpenWithEntry.fromPlatformMessage(<Object?, Object?>{
        'id': 'reader',
        'label': '阅读器',
        'icon': <Object?, Object?>{
          'rgba': Uint8List(3),
          'width': 1,
          'height': 1,
        },
      }),
      throwsFormatException,
    );
  });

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
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(platform.queryCount, 1);
    expect(find.byKey(const ValueKey('app-open-with-dialog')), findsOneWidget);
    expect(find.byType(RawImage), findsOneWidget);
    expect(find.text('阅读器'), findsOneWidget);
    expect(find.text('编辑器'), findsOneWidget);

    await tester.tap(find.text('编辑器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(platform.openedPath, path);
    expect(platform.openedHandler?.id, 'editor');
    expect(tester.takeException(), isNull);
  });

  testWidgets('open-with grid adds columns as the dialog widens', (
    tester,
  ) async {
    final narrow = await _openChooserAndReadColumns(
      tester,
      size: const Size(400, 800),
      platform: TargetPlatform.android,
    );
    expect(narrow, 3);
    expect(tester.takeException(), isNull);

    final wide = await _openChooserAndReadColumns(
      tester,
      size: const Size(1400, 900),
      platform: TargetPlatform.windows,
    );
    expect(wide, greaterThan(narrow));
    expect(wide, 10);
    expect(tester.takeException(), isNull);

    // Representative two-line labels and details must also survive the text
    // scale that matches the real Windows label metrics.
    final scaled = await _openChooserAndReadColumns(
      tester,
      size: const Size(1400, 900),
      platform: TargetPlatform.windows,
      textScaler: 1.45,
    );
    expect(scaled, wide);
    expect(tester.takeException(), isNull);
  });

  testWidgets('open-with dialog returns exactly the tapped handler', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AppOpenWithEntry? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.windows),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () async {
                  selected = await showAppMoreWaysToOpenDialog(
                    context,
                    handlers: _representativeHandlers,
                    filePath: '/tmp/季度报告 2026.txt',
                  );
                },
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const ValueKey('app-open-with-file')), findsOneWidget);
    expect(find.text('季度报告 2026.txt'), findsOneWidget);
    expect(find.text('/tmp/季度报告 2026.txt'), findsOneWidget);
    expect(find.text('Visual Studio Code 代码编辑器'), findsOneWidget);

    await tester.tap(find.text('Visual Studio Code 代码编辑器'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(selected?.id, 'vscode');
    expect(tester.takeException(), isNull);
  });
}

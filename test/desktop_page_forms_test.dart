import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  TargetPlatform platform = TargetPlatform.windows,
  double width = 1280,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.create(
        seedColor: Colors.blue,
        brightness: Brightness.light,
        platform: platform,
      ),
      builder: (context, content) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: content!,
      ),
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'real settings consumer uses the navigation width before resizing',
    (tester) async {
      await _pump(
        tester,
        SettingsPage(themeMode: ThemeMode.system, onThemeModeChanged: (_) {}),
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('settings-wide-master')))
            .width,
        AppAdaptiveNavigationBar.sidebarExpandedWidth,
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final (platform, width, expected) in [
    (TargetPlatform.windows, 1280.0, 224.0),
    (TargetPlatform.windows, 1000.0, 196.0),
    (TargetPlatform.android, 1280.0, 412.0),
    (TargetPlatform.android, 1000.0, 360.0),
  ]) {
    testWidgets('master profile $platform at $width matches navigation', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppAdaptiveMasterDetailLayout(
          masterKey: ValueKey('master'),
          detailKey: ValueKey('detail'),
          master: SizedBox.expand(),
          detail: SizedBox.expand(),
        ),
        platform: platform,
        width: width,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('master'))).width,
        expected,
      );
      final material = tester.widget<Material>(
        find.byKey(const ValueKey('detail')),
      );
      expect(
        material.borderRadius,
        BorderRadius.horizontal(
          left: Radius.circular(platform == TargetPlatform.windows ? 10 : 24),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('landscape mobile master-detail rounds both left corners', (
    tester,
  ) async {
    await _pump(
      tester,
      Column(
        children: [
          Expanded(
            child: AppAdaptiveMasterDetailLayout(
              detailKey: const ValueKey('landscape-adaptive-detail'),
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
          Expanded(
            child: AppSidebarMasterDetailLayout(
              compactSidebarOpen: false,
              onCompactSidebarChanged: (_) {},
              detailKey: const ValueKey('landscape-context-detail'),
              sidebar: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ],
      ),
      platform: TargetPlatform.android,
      width: 900,
    );
    // Mobile keeps its own 24dp pane profile on the wide presentation.
    const expected = BorderRadius.only(
      topLeft: Radius.circular(24),
      bottomLeft: Radius.circular(24),
    );
    for (final key in [
      'landscape-adaptive-detail',
      'landscape-context-detail',
    ]) {
      final detail = tester.widget<Material>(find.byKey(ValueKey(key)));
      expect(detail.borderRadius, expected, reason: key);
      final radius = detail.borderRadius! as BorderRadius;
      expect(radius.topLeft.x, greaterThan(0), reason: key);
      expect(radius.bottomLeft.x, greaterThan(0), reason: key);
      expect(radius.topRight, Radius.zero, reason: key);
      expect(radius.bottomRight, Radius.zero, reason: key);
      expect(detail.clipBehavior, Clip.antiAlias, reason: key);
      expect(detail.color!.a, 1, reason: key);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact context master-detail keeps a square detail page', (
    tester,
  ) async {
    await _pump(
      tester,
      AppSidebarMasterDetailLayout(
        compactSidebarOpen: false,
        onCompactSidebarChanged: (_) {},
        detailKey: const ValueKey('compact-context-detail'),
        sidebar: const SizedBox.expand(),
        detail: const SizedBox.expand(),
      ),
      platform: TargetPlatform.android,
      width: 700,
    );
    expect(
      find.byKey(const ValueKey('app-sidebar-master-detail-compact')),
      findsOneWidget,
    );
    final detail = tester.widget<Material>(
      find.byKey(const ValueKey('compact-context-detail')),
    );
    expect(detail.borderRadius, isNull);
    expect(detail.color!.a, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explicit master width and radius override desktop defaults', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppAdaptiveMasterDetailLayout(
        masterKey: ValueKey('master'),
        detailKey: ValueKey('detail'),
        masterWidth: 300,
        detailRadius: 18,
        master: SizedBox.expand(),
        detail: SizedBox.expand(),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('master'))).width, 300);
    expect(
      tester
          .widget<Material>(find.byKey(const ValueKey('detail')))
          .borderRadius,
      const BorderRadius.horizontal(left: Radius.circular(18)),
    );
  });

  testWidgets(
    'sidebar master-detail shares width, breakpoint and opaque detail',
    (tester) async {
      await _pump(
        tester,
        AppSidebarMasterDetailLayout(
          compactSidebarOpen: false,
          onCompactSidebarChanged: (_) {},
          sidebarKey: const ValueKey('sidebar'),
          detailKey: const ValueKey('detail'),
          sidebar: const SizedBox.expand(),
          detail: const SizedBox.expand(),
        ),
        width: 1000,
      );
      expect(
        find.byKey(const ValueKey('app-sidebar-master-detail-wide')),
        findsOneWidget,
      );
      expect(tester.getSize(find.byKey(const ValueKey('sidebar'))).width, 196);
      final detail = tester.widget<Material>(
        find.byKey(const ValueKey('detail')),
      );
      expect(detail.color!.a, 1);
      expect(
        detail.borderRadius,
        const BorderRadius.horizontal(left: Radius.circular(10)),
      );
    },
  );

  testWidgets(
    'page header and selection row use desktop geometry at large text',
    (tester) async {
      for (final textScale in [1.0, 2.25, 3.375]) {
        await _pump(
          tester,
          Column(
            children: [
              const AppPageHeader(
                title: '组件 / Components',
                subtitle: '展示 / Showcase',
              ),
              AppMasterDetailSelectionTile(
                selected: true,
                title: const Text('显示与文字大小'),
                onTap: () {},
              ),
            ],
          ),
          textScale: textScale,
        );
        final height = tester.getSize(find.byType(AppPageHeader)).height;
        expect(height, greaterThanOrEqualTo(56));
        expect(
          tester.getSize(find.byType(ListTile)).height,
          greaterThanOrEqualTo(32),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}

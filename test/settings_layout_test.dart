import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app_shell.dart';
import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/app_page_header.dart';

void main() {
  testWidgets('desktop settings owns equal master and detail pane headers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(1200, 800),
              padding: EdgeInsets.only(top: 24),
            ),
            child: SettingsPage(
              themeMode: ThemeMode.system,
              onThemeModeChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);

    final master = find.byKey(const ValueKey('settings-wide-master'));
    final detail = find.byKey(const ValueKey('settings-wide-detail'));
    final masterHeader = find.byKey(const ValueKey('settings-master-header'));
    final detailHeader = find.byKey(const ValueKey('settings-detail-header-0'));
    final masterRect = tester.getRect(master);
    final detailRect = tester.getRect(detail);
    final masterHeaderRect = tester.getRect(masterHeader);
    final detailHeaderRect = tester.getRect(detailHeader);

    expect(find.byType(AppAdaptiveMasterDetailLayout), findsOneWidget);
    expect(masterRect.top, closeTo(detailRect.top, .1));
    expect(masterRect.bottom, closeTo(detailRect.bottom, .1));
    expect(masterRect.height, closeTo(detailRect.height, .1));
    expect(detailRect.top, closeTo(0, .1));
    expect(detailRect.bottom, closeTo(800, .1));
    expect(masterHeaderRect.top, closeTo(24, .1));
    expect(detailHeaderRect.top, closeTo(24, .1));
    expect(masterHeaderRect.top, closeTo(detailHeaderRect.top, .1));
    expect(masterHeaderRect.bottom, closeTo(detailHeaderRect.bottom, .1));
    expect(masterHeaderRect.height, 72);
    expect(find.byType(AppPageHeader), findsNothing);
    expect(
      find.descendant(of: master, matching: find.byType(Divider)),
      findsNothing,
    );
    expect(
      find.descendant(of: detail, matching: find.byType(Divider)),
      findsNothing,
    );

    final masterTitle = tester.widget<Text>(
      find.descendant(of: masterHeader, matching: find.text('设置')),
    );
    final detailTitle = tester.widget<Text>(
      find.descendant(of: detailHeader, matching: find.text('外观')),
    );
    expect(masterTitle.style, detailTitle.style);
  });

  testWidgets('app shell keeps wide settings surface edge-to-edge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(1200, 800),
            padding: EdgeInsets.only(top: 24),
          ),
          child: AppShell(
            controller: AppShellController(),
            themeMode: ThemeMode.system,
            seedColor: Colors.deepPurple,
            onThemeModeChanged: (_) {},
            onSeedColorChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();

    final detail = find.byKey(const ValueKey('settings-wide-detail'));
    final detailHeader = find.byKey(const ValueKey('settings-detail-header-0'));
    expect(tester.getRect(detail).top, closeTo(0, .1));
    expect(tester.getRect(detailHeader).top, closeTo(24, .1));
  });
}

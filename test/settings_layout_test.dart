import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/app_content_page_switcher.dart';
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

  testWidgets('wide settings animates detail-page replacements', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsPage(
          themeMode: ThemeMode.system,
          onThemeModeChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppContentPageSwitcher), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-content-page-switcher')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings-wide-detail-section-0')),
      findsOneWidget,
    );

    await tester.tap(find.text('动效'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));

    expect(
      find.byKey(
        const ValueKey('settings-wide-detail-section-0'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey('settings-wide-detail-section-1'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-wide-detail-section-0')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('settings-wide-detail-section-1')),
      findsOneWidget,
    );
  });

  testWidgets('settings page keeps wide surface edge-to-edge', (tester) async {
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
          child: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final detail = find.byKey(const ValueKey('settings-wide-detail'));
    final detailHeader = find.byKey(const ValueKey('settings-detail-header-0'));
    expect(tester.getRect(detail).top, closeTo(0, .1));
    expect(tester.getRect(detailHeader).top, closeTo(24, .1));
  });

  testWidgets(
    'settings page preserves explicit detail across breakpoint changes',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('动效'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-detail-header-1')),
        findsOneWidget,
      );

      tester.view.physicalSize = const Size(700, 1000);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsOneWidget,
      );

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('settings-detail-header-1')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'wide preview returns to master when compact without explicit selection',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-detail-header-0')),
        findsOneWidget,
      );

      tester.view.physicalSize = const Size(700, 1000);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsNothing,
      );
      expect(find.byType(AppPageHeader), findsOneWidget);
      expect(find.text('设置'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'explicit wide detail becomes compact route and collapses back preserving state',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('动效'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-detail-header-1')),
        findsOneWidget,
      );

      tester.view.physicalSize = const Size(700, 1000);
      await tester.pump();
      await tester.pump();
      expect(
        find.byKey(
          const ValueKey('settings-master-detail-orientation-translate'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(SwitchListTile, '减少动态效果'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, '减少动态效果'),
            )
            .value,
        isTrue,
      );

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      var sawCollapseMotion = false;
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final transformFinder = find.byKey(
          const ValueKey('settings-master-detail-orientation-translate'),
          skipOffstage: false,
        );
        if (transformFinder.evaluate().isNotEmpty) {
          final transform = tester.widget<Transform>(transformFinder.first);
          if (transform.transform.getTranslation().x > 0.5) {
            sawCollapseMotion = true;
          }
        }
        if (find
            .byKey(const ValueKey('settings-compact-detail-route'))
            .evaluate()
            .isEmpty) {
          break;
        }
      }
      expect(sawCollapseMotion, isTrue);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('settings-detail-header-1')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, '减少动态效果'),
            )
            .value,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('appearance setting toggles the software title state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var showTitle = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => SettingsPage(
            themeMode: ThemeMode.system,
            showNavigationTitle: showTitle,
            onThemeModeChanged: (_) {},
            onShowNavigationTitleChanged: (value) {
              setState(() => showTitle = value);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('settings-show-navigation-title'));
    expect(toggle, findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(showTitle, isFalse);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
  });
}

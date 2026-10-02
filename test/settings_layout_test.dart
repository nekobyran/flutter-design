import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/app_content_page_switcher.dart';
import 'package:flutter_design/src/shared/widgets/app_master_detail_pane_header.dart';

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
    expect(masterHeaderRect.top, closeTo(0, .1));
    expect(detailHeaderRect.top, closeTo(0, .1));
    expect(masterHeaderRect.top, closeTo(detailHeaderRect.top, .1));
    expect(masterHeaderRect.bottom, closeTo(detailHeaderRect.bottom, .1));
    expect(masterHeaderRect.height, 96);
    expect(find.byType(AppMasterDetailPaneHeader), findsNWidgets(2));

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

  testWidgets(
    'compact settings master exposes selected feedback before detail route covers it',
    (tester) async {
      tester.view.physicalSize = const Size(700, 1000);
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

      final tile = find.byKey(
        const ValueKey('settings-master-item-1'),
        skipOffstage: false,
      );
      expect(
        tester.widget<AppMasterDetailSelectionTile>(tile).selected,
        isFalse,
      );

      await tester.tap(find.text('动效'));
      await tester.pump();

      expect(
        tester.widget<AppMasterDetailSelectionTile>(tile).selected,
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('settings-compact-detail-route')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'compact master keeps title geometry when expanding to wide layout',
    (tester) async {
      tester.view.physicalSize = const Size(700, 1000);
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

      Finder masterTitle() => find.descendant(
        of: find.byKey(const ValueKey('settings-master-header')),
        matching: find.text('设置'),
      );
      final compactHeader = find.byKey(
        const ValueKey('settings-master-header'),
      );
      final compactOffset =
          tester.getTopLeft(masterTitle()) - tester.getTopLeft(compactHeader);

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await tester.pumpAndSettle();

      final wideHeader = find.byKey(const ValueKey('settings-master-header'));
      final wideOffset =
          tester.getTopLeft(masterTitle()) - tester.getTopLeft(wideHeader);
      expect(wideOffset.dx, closeTo(compactOffset.dx, .01));
      expect(wideOffset.dy, closeTo(compactOffset.dy, .01));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact master to wide preview fades the new detail pane in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1000);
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

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));

    final opacityFinder = find.byKey(
      const ValueKey('app-content-page-switcher-initial-opacity'),
    );
    expect(opacityFinder, findsOneWidget);
    final opacity = tester.widget<Opacity>(opacityFinder).opacity;
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('settings-wide-detail-section-0')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'compact detail keeps title geometry while collapsing into wide detail',
    (tester) async {
      tester.view.physicalSize = const Size(700, 1000);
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

      final compactHeader = find.byKey(
        const ValueKey('settings-compact-detail-header-1'),
      );
      final compactTitle = find.descendant(
        of: compactHeader,
        matching: find.text('动效'),
      );
      final compactOffset =
          tester.getTopLeft(compactTitle) - tester.getTopLeft(compactHeader);

      tester.view.physicalSize = const Size(1200, 800);
      await tester.pump();
      await tester.pumpAndSettle();

      final wideHeader = find.byKey(const ValueKey('settings-detail-header-1'));
      final wideTitle = find.descendant(
        of: wideHeader,
        matching: find.text('动效'),
      );
      final wideOffset =
          tester.getTopLeft(wideTitle) - tester.getTopLeft(wideHeader);
      expect(wideOffset.dx, closeTo(compactOffset.dx, .01));
      expect(wideOffset.dy, closeTo(compactOffset.dy, .01));
      expect(tester.takeException(), isNull);
    },
  );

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
    expect(tester.getRect(detailHeader).top, closeTo(0, .1));
    final detailTitle = find.descendant(
      of: detailHeader,
      matching: find.text('外观'),
    );
    expect(tester.getTopLeft(detailTitle).dy, greaterThanOrEqualTo(24));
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
      expect(
        find.byKey(const ValueKey('settings-master-header')),
        findsOneWidget,
      );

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

  testWidgets(
    'settings controls update visual state before the host echoes values back',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      ThemeMode? changedTheme;
      bool? changedTitle;
      bool? changedAcrylic;
      await tester.pumpWidget(
        MaterialApp(
          home: SettingsPage(
            themeMode: ThemeMode.system,
            showNavigationTitle: true,
            acrylicMaterialEnabled: true,
            acrylicMaterialAvailable: true,
            onThemeModeChanged: (value) => changedTheme = value,
            onShowNavigationTitleChanged: (value) => changedTitle = value,
            onAcrylicMaterialChanged: (value) => changedAcrylic = value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('亮色'));
      await tester.pump();
      expect(changedTheme, ThemeMode.light);
      expect(
        tester
            .widget<RadioGroup<ThemeMode>>(find.byType(RadioGroup<ThemeMode>))
            .groupValue,
        ThemeMode.light,
      );

      final titleToggle = find.byKey(
        const ValueKey('settings-show-navigation-title'),
      );
      await tester.tap(titleToggle);
      await tester.pump(const Duration(milliseconds: 60));
      expect(changedTitle, isFalse);
      expect(tester.widget<SwitchListTile>(titleToggle).value, isFalse);

      final acrylicToggle = find.byKey(
        const ValueKey('settings-acrylic-material'),
      );
      await tester.tap(acrylicToggle);
      await tester.pump(const Duration(milliseconds: 60));
      expect(changedAcrylic, isFalse);
      expect(tester.widget<SwitchListTile>(acrylicToggle).value, isFalse);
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

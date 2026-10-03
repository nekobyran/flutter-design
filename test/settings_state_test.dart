import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/settings/settings_page.dart';

void main() {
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
          const ValueKey('app-master-detail-route-translate'),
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
          const ValueKey('app-master-detail-route-translate'),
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

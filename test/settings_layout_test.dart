import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/settings/settings_page.dart';

void main() {
  testWidgets('settings keeps real 1:6 and 6:1 panes after resize release', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(920, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = find.byKey(
      const ValueKey('app-vertical-split-ratio-handle'),
    );
    final drag = await tester.startGesture(tester.getCenter(handle));
    await drag.moveBy(const Offset(24, 0));
    await tester.pump();
    await drag.moveBy(const Offset(-2000, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    final master = find.byKey(const ValueKey('settings-wide-master'));
    final detail = find.byKey(const ValueKey('settings-wide-detail'));
    expect(
      tester.getSize(master).width / tester.getSize(detail).width,
      closeTo(1 / 6, .0001),
    );
    expect(tester.takeException(), isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(master).width / tester.getSize(detail).width,
      closeTo(6, .0001),
    );
    expect(tester.takeException(), isNull);
  });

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

  testWidgets(
    'wide settings keeps detail opaque above the shared acrylic root',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            platform: TargetPlatform.windows,
          ),
          builder: (context, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
          ),
        ),
      );
      await tester.pump();

      final master = tester.widget<Material>(
        find.byKey(const ValueKey('settings-wide-master')),
      );
      final detail = tester.widget<Material>(
        find.byKey(const ValueKey('settings-wide-detail')),
      );
      expect(master.color, Colors.transparent);
      expect(detail.color!.a, 1);
      expect(
        detail.borderRadius,
        const BorderRadius.only(
          topLeft: Radius.circular(10),
          bottomLeft: Radius.circular(10),
        ),
      );
    },
  );

  testWidgets('landscape mobile settings shares the wide pane boundary', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 800);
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

    final detail = tester.widget<Material>(
      find.byKey(const ValueKey('settings-wide-detail')),
    );
    expect(detail.color!.a, 1);
    expect(
      detail.borderRadius,
      const BorderRadius.only(
        topLeft: Radius.circular(24),
        bottomLeft: Radius.circular(24),
      ),
    );
    expect(tester.takeException(), isNull);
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
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final routeFade = find.byKey(
        const ValueKey('app-master-detail-route-surface-fade'),
        skipOffstage: false,
      );
      final routeSlide = find.byKey(
        const ValueKey('app-master-detail-route-translate'),
        skipOffstage: false,
      );
      expect(routeFade, findsOneWidget);
      expect(routeSlide, findsOneWidget);
      expect(
        tester.widget<FadeTransition>(routeFade).opacity.value,
        inExclusiveRange(0, 1),
      );
      expect(
        tester.widget<Transform>(routeSlide).transform.getTranslation().x,
        greaterThan(0),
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

  testWidgets(
    'wide settings master leaves the page from an independent route',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(
                    themeMode: ThemeMode.system,
                    onThemeModeChanged: (_) {},
                  ),
                ),
              ),
              child: const Text('打开设置'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开设置'));
      await tester.pumpAndSettle();

      final masterBack = find.byKey(
        const ValueKey('app-pane-header-auto-back'),
      );
      expect(masterBack, findsOneWidget);

      // The detail pane shares the master's route and must stay free of a back
      // button of its own.
      final detailHeader = find.byKey(
        const ValueKey('settings-detail-header-0'),
      );
      expect(
        find.descendant(
          of: detailHeader,
          matching: find.byIcon(Icons.arrow_back_rounded),
        ),
        findsNothing,
      );

      await tester.tap(masterBack);
      await tester.pumpAndSettle();
      expect(find.text('打开设置'), findsOneWidget);
    },
  );

  testWidgets(
    'compact settings master leaves the page from an independent route',
    (tester) async {
      tester.view.physicalSize = const Size(700, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(
                    themeMode: ThemeMode.system,
                    onThemeModeChanged: (_) {},
                  ),
                ),
              ),
              child: const Text('打开设置'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开设置'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('app-pane-header-auto-back')),
        findsOneWidget,
      );
    },
  );
}

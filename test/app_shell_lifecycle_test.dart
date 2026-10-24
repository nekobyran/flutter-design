import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/shared/platform/app_rules_override_storage.dart';
import 'package:flutter_design/src/shared/rules/app_rules_catalog.dart';
import 'package:flutter_design/src/shared/rules/app_rules_controller.dart';

import 'support/showcase/async_preferences.dart';
import 'support/showcase/glass_prewarm.dart';

Future<void> prewarmRulesCatalog(WidgetTester tester) async {
  await tester.runAsync(() async {
    final catalog = await AppRulesCatalog.load(rootBundle);
    expect(catalog.subjects, isNotEmpty);
  });
}

/// The rules catalog reads package assets through the real bundle. Under the
/// widget test fake clock those platform reads only finish while the real
/// event loop is allowed to run, so hand it a few short turns first.
Future<void> settleRulesCatalogLoad(WidgetTester tester) async {
  final search = find.byKey(const ValueKey('rules-search-field'));
  final failure = find.textContaining('读取规则目录失败');
  for (var attempt = 0; attempt < 200; attempt++) {
    await tester.pump();
    if (search.evaluate().isNotEmpty || failure.evaluate().isNotEmpty) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  expect(failure, findsNothing);
  await tester.pumpAndSettle();
}

Future<void> settleTopLevelTab(WidgetTester tester, String label) async {
  if (label == '规则') {
    await settleRulesCatalogLoad(tester);
  } else {
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(prewarmShowcaseGlassForWidgetTests);

  testWidgets(
    'top-level tabs repeatedly switch without leaked frame callbacks',
    (tester) async {
      useInMemorySharedPreferencesAsync();
      await prewarmRulesCatalog(tester);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      try {
        await tester.pumpWidget(const FlutterDesignShowcaseApp());
        await tester.pumpAndSettle();

        const labels = <String>['页面', '动画', '规则', '插件', '控件'];
        for (var round = 0; round < 5; round++) {
          for (final label in labels) {
            await tester.tap(
              find.descendant(
                of: find.byKey(
                  const ValueKey('app-adaptive-navigation-bottom-bar'),
                ),
                matching: find.text(label),
              ),
            );
            await settleTopLevelTab(tester, label);
            expect(tester.takeException(), isNull);
          }
        }

        for (var index = 0; index < 5; index++) {
          final page = find.byKey(
            ValueKey('app-navigation-page-$index'),
            skipOffstage: false,
          );
          expect(page, findsOneWidget);
          expect(
            tester.widget<AnimatedOpacity>(page).opacity,
            index == 0 ? 1 : 0,
          );
        }

        expect(tester.binding.transientCallbackCount, 0);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('top-level tab state survives switching away and back', (
    tester,
  ) async {
    useInMemorySharedPreferencesAsync();
    await prewarmRulesCatalog(tester);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    try {
      await tester.pumpWidget(const FlutterDesignShowcaseApp());
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
          matching: find.text('动画'),
        ),
      );
      await tester.pumpAndSettle();

      final trigger = find.byKey(
        const ValueKey('animation-dynamic-island-trigger'),
      );
      await tester.ensureVisible(trigger);
      await tester.pumpAndSettle();
      await tester.tap(trigger);
      await tester.pump();
      for (var frame = 0; frame < 70; frame += 1) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      final surface = find.byKey(const ValueKey('app-dynamic-island-surface'));
      final expandedSize = tester.getSize(surface);
      expect(expandedSize.width, greaterThan(300));
      expect(expandedSize.height, greaterThan(70));

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
          matching: find.text('规则'),
        ),
      );
      await settleTopLevelTab(tester, '规则');

      final search = find.byKey(const ValueKey('rules-search-field'));
      await tester.enterText(search, 'AppSlider');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
          matching: find.text('动画'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.getSize(surface).width, greaterThan(300));
      expect(tester.getSize(surface).height, greaterThan(70));
      expect(find.text('Luma UI Lab'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
          matching: find.text('规则'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller?.text, 'AppSlider');
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('default rule storage round-trips through the async platform', () async {
    useInMemorySharedPreferencesAsync();
    final first = SharedPreferencesAppRulesOverrideStorage();
    await first.save({
      'component/AppSlider:usage': AppRuleOverride(
        text: '测试持久化的规则',
        updatedAt: DateTime.utc(2026, 10, 25),
      ),
    });

    final restored = await SharedPreferencesAppRulesOverrideStorage().load();
    expect(restored['component/AppSlider:usage']?.text, '测试持久化的规则');
  });

  test('default rules controller loads through the async platform', () async {
    useInMemorySharedPreferencesAsync();
    final controller = AppRulesController();
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.catalog, isNotNull);
    expect(controller.error, isNull);
  });
}

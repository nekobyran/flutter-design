import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';

void main() {
  testWidgets(
    'top-level tabs repeatedly switch without leaked frame callbacks',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      try {
        await tester.pumpWidget(const LumaShowcaseApp());
        await tester.pumpAndSettle();

        const labels = <String>['页面', '动画', '规则', '控件'];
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
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }

        for (var index = 0; index < 4; index++) {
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
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    try {
      await tester.pumpWidget(const LumaShowcaseApp());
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
      await tester.pump(const Duration(milliseconds: 250));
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
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('Kotlin root tabs retain saveable destination state', () {
    final source = File(
      '../kotlin-design-template/project/kotlin-design-showcase/app/src/main/java/'
      'cc/nkbr/kotlindesign/showcase/ui/KotlinDesignShowcaseApp.kt',
    ).readAsStringSync();

    expect(source, contains('rememberSaveableStateHolder()'));
    expect(source, contains('tabStateHolder.SaveableStateProvider(tab)'));
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/animation/animation_page.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';

void main() {
  testWidgets('animation page exposes all shared motion scenes', (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnimationPage())),
    );
    await tester.pumpAndSettle();

    final heading = find.text('统一 Motion 场景目录');
    await tester.scrollUntilVisible(
      heading,
      420,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    expect(heading, findsOneWidget);
    for (final scene in AppMotionScene.values) {
      expect(
        find.byKey(ValueKey('motion-scene-${scene.name}')),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('animation page keeps the owned Material dialog motion demo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnimationPage())),
    );
    await tester.pumpAndSettle();

    final trigger = find.byKey(
      const ValueKey('animation-material-dialog-trigger'),
    );
    await tester.scrollUntilVisible(
      trigger,
      320,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('自有 Material 弹窗动画'), findsOneWidget);

    await tester.tap(trigger);
    await tester.pump();

    final scaleFinder = find.byKey(const ValueKey('app-material-dialog-scale'));
    final fadeFinder = find.byKey(const ValueKey('app-material-dialog-fade'));
    expect(scaleFinder, findsOneWidget);
    expect(fadeFinder, findsOneWidget);

    expect(
      tester.widget<ScaleTransition>(scaleFinder).scale.value,
      appMaterialDialogBeginScale,
    );
    expect(tester.widget<FadeTransition>(fadeFinder).opacity.value, 0);

    await tester.pump(const Duration(milliseconds: 100));
    final midScale = tester.widget<ScaleTransition>(scaleFinder).scale.value;
    final midOpacity = tester.widget<FadeTransition>(fadeFinder).opacity.value;
    expect(midScale, greaterThan(appMaterialDialogBeginScale));
    expect(midScale, lessThan(1));
    expect(midOpacity, greaterThan(0));
    expect(midOpacity, lessThan(1));

    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<ScaleTransition>(scaleFinder).scale.value, 1);
    expect(tester.widget<FadeTransition>(fadeFinder).opacity.value, 1);

    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(tester.widget<ScaleTransition>(scaleFinder).scale.value, 1);
    final exitOpacity = tester.widget<FadeTransition>(fadeFinder).opacity.value;
    expect(exitOpacity, greaterThan(0));
    expect(exitOpacity, lessThan(1));

    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('animation page exposes the Dynamic Island morph demo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AnimationPage())),
    );
    await tester.pumpAndSettle();

    final trigger = find.byKey(
      const ValueKey('animation-dynamic-island-trigger'),
    );
    await tester.ensureVisible(trigger);
    await tester.pumpAndSettle();

    expect(find.text('灵动岛消息动画'), findsOneWidget);
    final surface = find.byKey(const ValueKey('app-dynamic-island-surface'));
    expect(surface, findsOneWidget);
    expect(tester.getSize(surface), const Size(120, 27));

    await tester.tap(trigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final midSize = tester.getSize(surface);
    expect(midSize.width, greaterThan(120));
    expect(midSize.width, lessThan(348));
    expect(midSize.height, greaterThan(27));
    expect(find.text('灵动岛消息'), findsWidgets);

    for (var frame = 0; frame < 70; frame += 1) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final expandedSize = tester.getSize(surface);
    expect(expandedSize.width, greaterThan(300));
    expect(expandedSize.height, greaterThan(70));
  });

  testWidgets('animation page is stable at 2x DPI and 1.3x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const Scaffold(body: AnimationPage()),
      ),
    );
    await tester.pumpAndSettle();

    final islandSurface = find.byKey(
      const ValueKey('app-dynamic-island-surface'),
    );
    expect(islandSurface, findsOneWidget);
    expect(tester.getSize(islandSurface), const Size(120, 27));
    expect(tester.takeException(), isNull);

    final dialogTrigger = find.byKey(
      const ValueKey('animation-material-dialog-trigger'),
    );
    await tester.scrollUntilVisible(
      dialogTrigger,
      320,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(dialogTrigger);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'Kotlin Design keeps the same dialog enter transition mounted first',
    () {
      final source = File(
        'artifacts/kotlin-app-design/assets/widgets/AppDesignControls.kt',
      ).readAsStringSync();
      final motion = File(
        'artifacts/kotlin-app-design/assets/widgets/FlutterDesignMotion.kt',
      ).readAsStringSync();

      expect(
        source,
        contains('var animatedVisible by remember { mutableStateOf(false) }'),
      );
      expect(source, contains('withFrameNanos { }'));
      expect(source, contains('visible = animatedVisible'));
      expect(motion, contains('MaterialDialogEnterMillis = 400'));
      expect(motion, contains('MaterialDialogExitMillis = 150'));
      expect(motion, contains('MaterialDialogBeginScale = 0.80f'));
    },
  );
}

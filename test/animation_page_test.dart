import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/animation/animation_page.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';

void main() {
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
    await tester.ensureVisible(trigger);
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

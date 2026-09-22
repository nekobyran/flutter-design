import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';

void main() {
  testWidgets('top-level destinations keep their mounted state', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();

    for (final label in const <String>['页面', '动画', '规则', '控件']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    for (var index = 0; index < 4; index++) {
      final page = find.byKey(ValueKey('app-top-level-page-$index'));
      expect(page, findsOneWidget);
      expect(tester.widget<Offstage>(page).offstage, index != 0);
    }
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('animation state survives navigation away and back', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('动画').last);
    await tester.pumpAndSettle();
    final trigger = find.byKey(const ValueKey('animation-dynamic-island-trigger'));
    await tester.ensureVisible(trigger);
    await tester.tap(trigger);
    for (var frame = 0; frame < 70; frame += 1) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final surface = find.byKey(const ValueKey('app-dynamic-island-surface'));
    final expanded = tester.getSize(surface);
    expect(expanded.width, greaterThan(300));

    await tester.tap(find.text('规则').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('动画').last);
    await tester.pumpAndSettle();

    expect(tester.getSize(surface).width, greaterThan(300));
    expect(tester.takeException(), isNull);
  });
}

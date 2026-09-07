import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';

void main() {
  testWidgets(
    'showcase shell exposes controls pages animation and rules on wide layouts',

    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const LumaShowcaseApp());
      await tester.pumpAndSettle();

      expect(find.text('控件'), findsWidgets);
      expect(find.text('页面'), findsOneWidget);
      expect(find.text('动画'), findsOneWidget);
      expect(find.text('规则'), findsOneWidget);
      expect(find.text('概览'), findsNothing);
      expect(find.text('主题'), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);

      expect(
        find.byKey(const ValueKey('control-catalog-grid')),
        findsOneWidget,
      );
    },
  );

  testWidgets('pages destination restores the standard settings template', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('页面'));
    await tester.pumpAndSettle();

    expect(find.text('标准页面'), findsOneWidget);
    expect(find.text('标准设置页面'), findsOneWidget);
    await tester.tap(find.text('标准设置页面'));
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsWidgets);
    expect(find.text('外观'), findsOneWidget);
  });

  testWidgets('uses bottom navigation on compact width', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('控件'), findsWidgets);
    expect(find.text('页面'), findsOneWidget);
    expect(find.text('动画'), findsOneWidget);
    expect(find.text('规则'), findsOneWidget);
  });
}

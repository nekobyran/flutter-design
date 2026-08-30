import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';

void main() {
  testWidgets(
    'showcase shell exposes only controls and rules on wide layouts',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const LumaShowcaseApp());
      await tester.pumpAndSettle();

      expect(find.text('控件'), findsWidgets);
      expect(find.text('规则'), findsOneWidget);
      expect(find.text('概览'), findsNothing);
      expect(find.text('主题'), findsNothing);
      expect(find.text('设置'), findsNothing);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(
        find.byKey(const ValueKey('control-catalog-grid')),
        findsOneWidget,
      );
    },
  );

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
    expect(find.text('规则'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_content_page_switcher.dart';

void main() {
  testWidgets('renders adaptive showcase destinations', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LumaShowcaseApp());
    await tester.pumpAndSettle();

    expect(find.text('Luma UI Lab'), findsWidgets);
    expect(find.text('组件'), findsOneWidget);
    expect(find.text('主题'), findsWidgets);
    expect(find.text('设置'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(AppContentPageSwitcher), findsOneWidget);

    final adaptiveNavigation = find.byType(AppAdaptiveNavigationBar);
    final rail = tester.widget<NavigationRail>(
      find.descendant(
        of: adaptiveNavigation,
        matching: find.byType(NavigationRail),
      ),
    );
    expect(rail.groupAlignment, 0);
    expect(rail.leadingAtTop, isTrue);
    expect(
      find.descendant(
        of: adaptiveNavigation,
        matching: find.byType(VerticalDivider),
      ),
      findsNothing,
    );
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
  });
}

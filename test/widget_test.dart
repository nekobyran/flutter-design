import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';

import 'support/showcase/glass_prewarm.dart';

Finder navigationDestination(String label) => find.byWidgetPredicate(
  (widget) =>
      widget.key == ValueKey('app-navigation-destination-$label') ||
      widget is NavigationDestination && widget.label == label,
);

void main() {
  setUpAll(prewarmShowcaseGlassForWidgetTests);

  testWidgets(
    'showcase shell exposes controls pages animation plugins and rules on wide layouts',

    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const FlutterDesignShowcaseApp());
        await tester.pumpAndSettle();

        expect(navigationDestination('控件'), findsOneWidget);
        expect(navigationDestination('页面'), findsOneWidget);
        expect(navigationDestination('动画'), findsOneWidget);
        expect(navigationDestination('插件'), findsOneWidget);
        expect(navigationDestination('规则'), findsOneWidget);
        expect(find.text('概览'), findsNothing);
        expect(find.text('主题'), findsNothing);
        expect(
          find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
          findsOneWidget,
        );

        expect(
          find.byKey(const ValueKey('control-catalog-grid')),
          findsOneWidget,
        );
      } finally {
        // The widget-test binding checks foundation debug variables before its
        // tear-down callbacks run, so the override has to be restored here.
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('pages destination restores the standard settings template', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();
    await tester.tap(navigationDestination('页面'));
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

    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
      findsNothing,
    );
    expect(navigationDestination('控件'), findsOneWidget);
    expect(navigationDestination('页面'), findsOneWidget);
    expect(navigationDestination('动画'), findsOneWidget);
    expect(navigationDestination('插件'), findsOneWidget);
    expect(navigationDestination('规则'), findsOneWidget);
  });
}

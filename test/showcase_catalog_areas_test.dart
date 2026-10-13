import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';

Finder navigationDestination(String label) => find.byWidgetPredicate(
  (widget) =>
      widget.key == ValueKey('app-navigation-destination-$label') ||
      widget is NavigationDestination && widget.label == label,
);

void main() {
  test(
    'catalog areas keep controls, pages, and animation definitions apart',
    () {
      expect(
        controlCatalogForArea(
          ControlShowcaseArea.pages,
        ).map((definition) => definition.id).toSet(),
        {
          'app-master-detail',
          'app-sidebar-master-detail',
          'app-sidebar-layout',
          'app-adaptive-conversation-sidebar',
          'app-adaptive-navigation',
          'app-pinned-multi-select',
          'app-liquid-glass-bottom-bar',
        },
      );
      expect(
        controlCatalogForArea(
          ControlShowcaseArea.animation,
        ).map((definition) => definition.id).toSet(),
        {
          'app-motion-effects',
          'app-material-dialog',
          'app-independent-page-transition',
          'app-content-switcher',
          'app-seamless-card',
          'app-dynamic-island-message',
          'app-toast',
        },
      );
      expect(
        controlCatalogForArea(
          ControlShowcaseArea.controls,
        ).map((definition) => definition.id).toSet().intersection({
          'app-master-detail',
          'app-seamless-card',
          'app-toast',
        }),
        isEmpty,
      );
    },
  );

  testWidgets('pages area uses the shared catalog cards', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();
    await tester.tap(navigationDestination('页面'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('page-catalog-grid')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('standard-settings-page-2-entry')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('page-card-app-sidebar-master-detail')),
      findsOneWidget,
    );
  });

  testWidgets(
    'animation area uses cards and keeps the island preview visible',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const FlutterDesignShowcaseApp());
      await tester.pumpAndSettle();
      await tester.tap(navigationDestination('动画'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('animation-catalog-grid')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('animation-dynamic-island-feature')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('animation-dynamic-island-trigger')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('animation-card-app-seamless-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('animation-card-app-toast')),
        findsOneWidget,
      );
    },
  );

  testWidgets('plugins area opens a complete solution detail', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();
    await tester.tap(navigationDestination('插件'));
    await tester.pumpAndSettle();

    expect(find.text('插件 / 解决办法'), findsOneWidget);
    expect(find.byKey(const ValueKey('plugins-catalog-grid')), findsOneWidget);
    final acrylic = find.byKey(const ValueKey('plugin-card-acrylic-material'));
    expect(acrylic, findsOneWidget);

    await tester.tap(acrylic);
    await tester.pumpAndSettle();

    expect(find.text('亚克力 / Mica 材质'), findsOneWidget);
    expect(find.text('问题'), findsOneWidget);
    expect(find.text('解决办法'), findsOneWidget);
    expect(find.text('关键代码位置'), findsOneWidget);
    expect(find.text('相关插件与能力'), findsOneWidget);
    expect(find.text('flutter_acrylic'), findsOneWidget);
    expect(
      find.text('plugin/flutter_design_windows/windows/window_chrome_host.cpp'),
      findsOneWidget,
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('portrait and landscape share navigation state and chrome', (tester) async {
    final controller = AppAdaptiveNavigationController(initialIndex: 1);
    addTearDown(controller.dispose);
    const destinations = <AppDestination>[
      AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
      AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
    ];

    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: FdTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            surfaceMode: FdSurfaceMode.backdrop,
          ),
          home: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: destinations,
            appTitle: 'Luma UI Lab',
            appIcon: Icons.auto_awesome_mosaic_rounded,
            quickActions: [
              AppNavigationQuickAction(
                label: '搜索控件',
                icon: Icons.search_rounded,
                onPressed: () => controller.select(0),
              ),
            ],
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpAt(const Size(480, 900));
    expect(find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')), findsOneWidget);
    expect(controller.value, 1);

    await pumpAt(const Size(1200, 720));
    expect(find.byKey(const ValueKey('app-adaptive-navigation-sidebar')), findsOneWidget);
    expect(find.byKey(const ValueKey('app-navigation-sidebar-header')), findsOneWidget);
    expect(find.text('Luma UI Lab'), findsOneWidget);
    expect(find.text('搜索控件'), findsOneWidget);
    expect(controller.value, 1);

    await tester.tap(find.text('搜索控件'));
    await tester.pumpAndSettle();
    expect(controller.value, 0);
    expect(find.byKey(const ValueKey('app-navigation-indicator')), findsOneWidget);
  });

  testWidgets('navigation indicator settles immediately under reduced motion', (tester) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(1200, 720), disableAnimations: true),
          child: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: const <AppDestination>[
              AppDestination('A', Icons.looks_one_outlined, Icons.looks_one),
              AppDestination('B', Icons.looks_two_outlined, Icons.looks_two),
            ],
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    controller.select(1);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
}

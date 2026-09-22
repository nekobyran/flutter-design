import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('adaptive navigation preserves selection across orientation', (tester) async {
    final controller = AppAdaptiveNavigationController(initialIndex: 1);
    addTearDown(controller.dispose);
    const destinations = <AppDestination>[
      AppDestination('One', Icons.looks_one_outlined, Icons.looks_one_rounded),
      AppDestination('Two', Icons.looks_two_outlined, Icons.looks_two_rounded),
    ];
    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
        theme: FdTheme.create(
          seedColor: Colors.blue,
          brightness: Brightness.light,
          surfaceMode: FdSurfaceMode.backdrop,
        ),
        home: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: destinations,
          appTitle: 'Package host',
          quickActions: [AppNavigationQuickAction(
            label: 'Search',
            icon: Icons.search_rounded,
            onPressed: () {},
          )],
          child: const SizedBox.expand(),
        ),
      ));
      await tester.pumpAndSettle();
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpAt(const Size(480, 900));
    expect(find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')), findsOneWidget);
    expect(controller.value, 1);

    await pumpAt(const Size(1200, 720));
    expect(find.byKey(const ValueKey('app-adaptive-navigation-sidebar')), findsOneWidget);
    expect(controller.value, 1);
    expect(find.text('Package host'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    final tint = tester.widget<ColoredBox>(
      find.byKey(const ValueKey('app-navigation-acrylic-tint')),
    );
    expect(tint.color.a, closeTo(.72, .001));
    expect(find.byKey(const ValueKey('app-navigation-indicator')), findsOneWidget);
  });

  testWidgets('adaptive navigation disables indicator motion when requested', (tester) async {
    final controller = AppAdaptiveNavigationController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(size: Size(1200, 720), disableAnimations: true),
        child: AppAdaptiveNavigationBar(
          controller: controller,
          destinations: const <AppDestination>[
            AppDestination('One', Icons.looks_one_outlined, Icons.looks_one),
            AppDestination('Two', Icons.looks_two_outlined, Icons.looks_two),
          ],
          child: const SizedBox.expand(),
        ),
      ),
    ));
    controller.select(1);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
}

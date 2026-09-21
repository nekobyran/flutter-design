import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'public adaptive navigation preserves selection across orientation changes',
    (tester) async {
      final controller = AppAdaptiveNavigationController(initialIndex: 1);
      addTearDown(controller.dispose);
      const destinations = <AppDestination>[
        AppDestination(
          'One',
          Icons.looks_one_outlined,
          Icons.looks_one_rounded,
        ),
        AppDestination(
          'Two',
          Icons.looks_two_outlined,
          Icons.looks_two_rounded,
        ),
      ];

      Future<void> pumpAt(Size size) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(
              seedColor: Colors.blue,
              brightness: Brightness.light,
              transparentWindow: true,
            ),
            home: AppAdaptiveNavigationBar(
              controller: controller,
              destinations: destinations,
              appTitle: 'Package host',
              quickActions: [
                AppNavigationQuickAction(
                  label: 'Search',
                  icon: Icons.search_rounded,
                  onPressed: () {},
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
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
        findsOneWidget,
      );
      expect(controller.value, 1);

      await pumpAt(const Size(1200, 720));
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-sidebar')),
        findsOneWidget,
      );
      expect(controller.value, 1);
      expect(find.text('Package host'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      final sidebarFinder = find.byKey(
        const ValueKey('app-adaptive-navigation-sidebar'),
      );
      final sidebar = tester.widget<Material>(sidebarFinder);
      final hierarchy = Theme.of(
        tester.element(sidebarFinder),
      ).extension<AppSurfaceHierarchy>()!;
      expect(sidebar.color, Colors.transparent);
      final tint = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('app-navigation-acrylic-tint')),
      );
      expect(tint.color, hierarchy.navigationSurface);
      expect(tint.color.a, closeTo(.72, .001));
      expect(
        find.byKey(const ValueKey('app-navigation-acrylic-filter')),
        findsOneWidget,
      );
    },
  );
}

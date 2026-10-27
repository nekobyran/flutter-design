import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'public mobile navigation rotates bottom destinations into a centered rail',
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
              platform: TargetPlatform.android,
            ),
            home: AppAdaptiveNavigationBar(
              controller: controller,
              sidebarResizable: true,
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
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-bottom-bar')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('app-adaptive-navigation-mobile-rail')),
        findsOneWidget,
      );
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.groupAlignment, 0);
      expect(rail.labelType, NavigationRailLabelType.all);
      expect(controller.value, 1);
      expect(find.text('Package host'), findsNothing);
      expect(find.text('Search'), findsNothing);
      expect(
        find.byKey(const ValueKey('app-navigation-sidebar-ratio-handle')),
        findsNothing,
      );
      await tester.tap(find.text('One'));
      await tester.pumpAndSettle();
      expect(controller.value, 0);
      await pumpAt(const Size(480, 900));
      expect(find.byType(NavigationRail), findsNothing);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0,
      );
    },
  );

  testWidgets(
    'public desktop navigation keeps its title, actions and acrylic tint',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            transparentWindow: true,
            platform: TargetPlatform.windows,
          ),
          home: AppAdaptiveNavigationBar(
            selectedIndex: 1,
            destinations: const [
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
            ],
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
      expect(find.byType(NavigationRail), findsNothing);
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
        findsNothing,
      );
    },
  );
}

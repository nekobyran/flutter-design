import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_acrylic_material.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  testWidgets('landscape adaptive navigation visual hierarchy', (tester) async {
    tester.view.physicalSize = const Size(1200, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppAdaptiveNavigationController(initialIndex: 1);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
          transparentWindow: true,
          platform: TargetPlatform.windows,
        ),
        home: AppAcrylicMaterial(
          visible: true,
          child: AppAdaptiveNavigationBar(
            controller: controller,
            destinations: const <AppDestination>[
              AppDestination(
                '控件',
                Icons.widgets_outlined,
                Icons.widgets_rounded,
              ),
              AppDestination(
                '页面',
                Icons.web_asset_outlined,
                Icons.web_asset_rounded,
              ),
              AppDestination(
                '动画',
                Icons.animation_outlined,
                Icons.animation_rounded,
              ),
              AppDestination(
                '规则',
                Icons.rule_folder_outlined,
                Icons.rule_folder_rounded,
              ),
            ],
            appTitle: 'Luma UI Lab',
            appIcon: Icons.auto_awesome_rounded,
            quickActions: [
              AppNavigationQuickAction(
                label: '搜索控件',
                icon: Icons.search_rounded,
                onPressed: () {},
              ),
            ],
            child: ColoredBox(
              color: const Color(0xFF151318),
              child: Center(
                child: Text(
                  'Material hierarchy',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(AppAdaptiveNavigationBar),
      matchesGoldenFile('goldens/adaptive_navigation_landscape.png'),
    );
  });
}

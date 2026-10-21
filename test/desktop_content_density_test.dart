import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/catalog/showcase_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'desktop catalog fits thirty complete bilingual cards at 1200x900',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> pump(double scale) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.create(
              seedColor: Colors.indigo,
              brightness: Brightness.light,
              platform: TargetPlatform.windows,
            ),
            builder: (context, child) =>
                AppTextScale(scale: scale, child: child!),
            home: Scaffold(
              body: ShowcaseCatalogGrid(
                itemCount: 40,
                itemBuilder: (context, index) => ShowcaseCatalogCard(
                  cardKey: ValueKey('density-card-$index'),
                  icon: Icons.view_sidebar,
                  title: '标准侧栏主从页面',
                  englishName: 'AppSidebarMasterDetailLayout',
                  subtitle: '支持主从页面与侧边导航，根据可用空间自动调整布局。',
                  owned: true,
                  onTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pump(1);
      final thirtieth = find.byKey(const ValueKey('density-card-29'));
      expect(thirtieth, findsOneWidget);
      expect(tester.getRect(thirtieth).bottom, lessThanOrEqualTo(900));
      expect(tester.takeException(), isNull);

      await pump(1.75);
      expect(
        tester.getSize(find.byKey(const ValueKey('density-card-0'))).height,
        greaterThan(136),
      );
      expect(find.text('AppSidebarMasterDetailLayout'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('category bar adapts desktop spacing and retains large text', (
    tester,
  ) async {
    Future<double> pump(TargetPlatform platform, double scale) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: Colors.indigo,
            brightness: Brightness.light,
            platform: platform,
          ),
          builder: (context, child) =>
              AppTextScale(scale: scale, child: child!),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: AppCategoryBar(
                labels: const ['常规设置', '显示与字体'],
                selectedIndex: 0,
                onSelected: (_) {},
                actions: [
                  IconButton(onPressed: () {}, icon: const Icon(Icons.save)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byType(AppCategoryBar)).height;
    }

    final desktop = await pump(TargetPlatform.windows, 1);
    final large = await pump(TargetPlatform.windows, 2);
    final mobile = await pump(TargetPlatform.android, 1);
    expect(desktop, 40);
    expect(large, greaterThan(desktop));
    expect(mobile, 52);
  });
}

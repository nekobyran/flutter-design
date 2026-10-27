import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final platform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await AppLiquidGlassPage.prewarm();
    } finally {
      debugDefaultTargetPlatformOverride = platform;
    }
    await AppRulesCatalog.load(rootBundle);
  });
  setUp(() {
    final preferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = preferences);
  });
  testWidgets('public showcase core loads its own package assets', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();
    expect(find.text('自绘文件选择器'), findsWidgets);
    expect(find.text('AppFilePickerButton'), findsWidgets);
    final rules = find.descendant(
      of: find.byType(NavigationRail),
      matching: find.text('规则'),
    );
    await tester.tap(rules);
    // Let the package's real asset and preference futures complete before
    // settling the route; its loading indicator keeps scheduling frames.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppRulesEditor), findsOneWidget);
    expect(
      find.byKey(const ValueKey('rules-export-all')).hitTestable(),
      findsOneWidget,
    );
    expect(
      tester.widget<AppTextEditor>(find.byType(AppTextEditor)).initialText,
      isNotEmpty,
    );
    expect(find.textContaining('读取规则目录失败'), findsNothing);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'public motion wrapper reverses from the visible intermediate frame',
    (tester) async {
      var target = const AppMotionValues();
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Center(
                child: AppMotionEffects(
                  target: target,
                  damping: AppMotionDamping.overdamped,
                  child: const SizedBox(
                    width: 80,
                    height: 80,
                    child: Text('Stable child'),
                  ),
                ),
              );
            },
          ),
        ),
      );
      update(
        () =>
            target = const AppMotionValues(opacity: .1, offset: Offset(90, 0)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final before = tester.getTopLeft(find.text('Stable child'));
      update(() => target = const AppMotionValues());
      await tester.pump();
      expect(
        (tester.getTopLeft(find.text('Stable child')) - before).distance,
        lessThan(.01),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

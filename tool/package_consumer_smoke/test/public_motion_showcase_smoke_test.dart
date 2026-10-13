import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    final rules = find.byKey(const ValueKey('app-navigation-destination-规则'));
    await tester.tap(rules);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('raw-rule-text-总则')), findsOneWidget);
    expect(find.textContaining('读取规则原文失败'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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

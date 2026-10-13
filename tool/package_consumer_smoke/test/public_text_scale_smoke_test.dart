import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('public root text scope reaches a dialog without a DPR factor', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(2000, 1600);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    late TextScaler dialogScaler;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => AppTextScale(scale: 1.5, child: child!),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) {
                dialogScaler = MediaQuery.textScalerOf(context);
                return const AlertDialog(content: Text('Global dialog text'));
              },
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(dialogScaler.scale(14), 31.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('public text setting supports keyboard commit and reset', (
    tester,
  ) async {
    final preferences = AppTextScalePreferences();
    addTearDown(preferences.dispose);
    var committed = 1.0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: preferences,
            builder: (_, _) => AppTextScaleSetting(
              scale: preferences.scale,
              onChanged: preferences.preview,
              onChangeEnd: (value) => committed = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final beforeKey = preferences.scale;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(preferences.scale, greaterThan(beforeKey));
    expect(committed, preferences.scale);
    await tester.tap(find.byKey(const ValueKey('app-text-scale-reset')));
    await tester.pumpAndSettle();
    expect(preferences.scale, AppTextScalePreferences.defaultScale);
    expect(committed, AppTextScalePreferences.defaultScale);
    expect(tester.takeException(), isNull);
  });
}

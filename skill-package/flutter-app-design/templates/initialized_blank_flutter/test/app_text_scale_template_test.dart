import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/app.dart';
import 'package:initialized_blank_flutter/src/shared/platform/app_text_scale_preferences.dart';

void main() {
  for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
    testWidgets('blank template $platform composes the root text preference', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(2400, 1800);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      final preferences = AppTextScalePreferences()..preview(1.5);
      addTearDown(() {
        preferences.dispose();
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetDevicePixelRatio();
        tester.view.resetPhysicalSize();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpWidget(App(textPreferences: preferences));
      await tester.pumpAndSettle();
      final context = tester.element(find.text('Ready'));
      expect(
        MediaQuery.textScalerOf(context).scale(14),
        platform == TargetPlatform.windows ? 31.5 : 21,
      );
      expect(
        Theme.of(context).textTheme.bodyMedium!.fontSize,
        platform == TargetPlatform.windows
            ? 14
            : Typography.material2021(
                platform: platform,
              ).englishLike.bodyMedium!.fontSize,
      );
      final problem = tester.takeException();
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
      expect(problem, isNull);
    });
  }
}

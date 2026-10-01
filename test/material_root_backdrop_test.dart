import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';

void main() {
  testWidgets(
    'native backdrop survives the root Navigator and route round trip',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      const channel = MethodChannel('app/windows_backdrop');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        // The material layer decodes the wallpaper path, so the host answers
        // that probe with a string the way the Windows runner does.
        if (call.method == 'wallpaperPath') {
          return r'C:\flutter-design\no-wallpaper-here.png';
        }
        return true;
      });
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(const LumaShowcaseApp());
      await tester.pumpAndSettle();

      List<ColoredBox> underlays({required bool root}) {
        final entries = find.byKey(
          const ValueKey('independent-page-surface-underlay'),
          skipOffstage: false,
        );
        return [
          for (final element in entries.evaluate())
            if (ModalRoute.of(element)!.isFirst == root)
              tester.widget<ColoredBox>(
                find
                    .descendant(
                      of: find.byElementPredicate(
                        (candidate) => candidate == element,
                        skipOffstage: false,
                      ),
                      matching: find.byType(ColoredBox, skipOffstage: false),
                    )
                    .first,
              ),
        ];
      }

      expect(underlays(root: true), isNotEmpty);
      expect(underlays(root: true).every((box) => box.color.a == 0), isTrue);
      final rootScaffold = tester.widget<Scaffold>(
        find
            .descendant(
              of: find.byType(AppAdaptiveNavigationBar),
              matching: find.byType(Scaffold),
            )
            .first,
      );
      expect(rootScaffold.backgroundColor!.a, closeTo(.42, .001));
      final navigation = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('app-navigation-acrylic-tint')),
      );
      expect(navigation.color.a, closeTo(.72, .001));
      final theme = Theme.of(
        tester.element(find.byType(AppAdaptiveNavigationBar)),
      );
      expect(theme.cardTheme.color!.a, 1);
      expect(theme.inputDecorationTheme.fillColor!.a, 1);
      expect(theme.dialogTheme.backgroundColor!.a, 1);
      // The scaffold must stay fully transparent in backdrop mode: an opaque
      // scaffold here is what covered the native material before.
      expect(theme.scaffoldBackgroundColor.a, 0);

      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(key: ValueKey('opaque-detail')),
        ),
      );
      await tester.pumpAndSettle();
      expect(underlays(root: false), isNotEmpty);
      expect(underlays(root: false).every((box) => box.color.a == 1), isTrue);
      navigator.pop();
      await tester.pumpAndSettle();
      expect(underlays(root: true).every((box) => box.color.a == 0), isTrue);
      expect(find.byType(AppAdaptiveNavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    },
  );
}

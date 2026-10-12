import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  Future<void> pumpDialogHost(
    WidgetTester tester, {
    required TargetPlatform platform,
  }) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        // AppTheme.create resolves the injected platform for its density and
        // layout tokens, while the returned ThemeData keeps the ambient
        // platform. Pin it on the host theme so the route resolves the same
        // desktop/mobile presentation under flutter_test.
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
          platform: platform,
        ).copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(padding: const EdgeInsets.only(top: 32)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                key: const ValueKey('open-material-dialog'),
                onPressed: () => showAppMaterialNameDialog(context),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open-material-dialog')));
    await tester.pump();
  }

  double blurSigma(WidgetTester tester) {
    final filter = tester
        .widget<BackdropFilter>(
          find.byKey(const ValueKey('app-material-dialog-desktop-blur')),
        )
        .filter
        .toString();
    final match = RegExp(r'ImageFilter\.blur\(([-0-9.]+),').firstMatch(filter);
    return double.parse(match!.group(1)!);
  }

  testWidgets('desktop dialog attaches to the top and deepens its blur', (
    tester,
  ) async {
    await pumpDialogHost(tester, platform: TargetPlatform.windows);
    await tester.pump();

    final blurFinder = find.byKey(
      const ValueKey('app-material-dialog-desktop-blur'),
    );
    final slideFinder = find.byKey(
      const ValueKey('app-material-dialog-desktop-slide'),
    );
    expect(blurFinder, findsOneWidget);
    expect(slideFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-material-dialog-scale')),
      findsNothing,
    );
    expect(
      tester.widget<SlideTransition>(slideFinder).position.value,
      const Offset(0, -1),
    );
    expect(blurSigma(tester), 0);

    await tester.pump(const Duration(milliseconds: 200));
    final midBlur = blurSigma(tester);
    final midSlide = tester.widget<SlideTransition>(slideFinder).position.value;
    expect(midBlur, greaterThan(0));
    expect(midBlur, lessThan(appMaterialDialogDesktopMaxBlurSigma));
    expect(midSlide.dy, greaterThan(-1));
    expect(midSlide.dy, lessThan(0));

    await tester.pumpAndSettle();
    expect(
      blurSigma(tester),
      closeTo(appMaterialDialogDesktopMaxBlurSigma, .01),
    );
    expect(
      tester.widget<SlideTransition>(slideFinder).position.value,
      Offset.zero,
    );

    final dialogFinder = find.byKey(const ValueKey('official-material-dialog'));
    final surfaceFinder = find
        .descendant(of: dialogFinder, matching: find.byType(Material))
        .first;
    final dialogRect = tester.getRect(surfaceFinder);
    final dialogTheme = Theme.of(tester.element(dialogFinder)).dialogTheme;
    final shape = dialogTheme.shape! as RoundedRectangleBorder;
    final radius = shape.borderRadius.resolve(TextDirection.ltr);

    expect(dialogRect.top, closeTo(0, .1));
    expect(
      dialogRect.width,
      greaterThanOrEqualTo(appMaterialDialogDesktopMinWidth),
    );
    expect(tester.widget<Material>(surfaceFinder).elevation, 0);
    expect(dialogTheme.elevation, 0);
    expect(dialogTheme.shadowColor, Colors.transparent);
    expect(radius.topLeft, Radius.zero);
    expect(radius.topRight, Radius.zero);
    expect(
      radius.bottomLeft.x,
      closeTo(appMaterialDialogDesktopBottomRadius, .01),
    );
    expect(
      radius.bottomRight.x,
      closeTo(appMaterialDialogDesktopBottomRadius, .01),
    );

    final titleRowRect = tester.getRect(
      find.byKey(const ValueKey('app-material-dialog-title-row')),
    );
    final titleTextRect = tester.getRect(
      find.byKey(const ValueKey('app-material-dialog-title')),
    );
    expect(titleRowRect.left - dialogRect.left, closeTo(24, .1));
    expect(titleRowRect.top - dialogRect.top, greaterThanOrEqualTo(24));
    expect(titleTextRect.left, lessThan(dialogRect.center.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile dialog keeps the existing center scale transition', (
    tester,
  ) async {
    await pumpDialogHost(tester, platform: TargetPlatform.android);
    await tester.pump();

    final scaleFinder = find.byKey(const ValueKey('app-material-dialog-scale'));
    expect(scaleFinder, findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-material-dialog-desktop-slide')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('app-material-dialog-desktop-blur')),
      findsNothing,
    );
    expect(
      tester.widget<ScaleTransition>(scaleFinder).scale.value,
      appMaterialDialogBeginScale,
    );
    expect(
      find.byKey(const ValueKey('app-material-dialog-title-row')),
      findsNothing,
    );
    expect(find.byIcon(Icons.create_new_folder_outlined), findsOneWidget);

    await tester.pumpAndSettle();
    expect(tester.widget<ScaleTransition>(scaleFinder).scale.value, 1);
    final dialogSurface = find
        .descendant(
          of: find.byKey(const ValueKey('official-material-dialog')),
          matching: find.byType(Material),
        )
        .first;
    expect(
      tester
          .getRect(find.byKey(const ValueKey('app-material-dialog-title')))
          .center
          .dx,
      closeTo(tester.getRect(dialogSurface).center.dx, .1),
    );
    expect(tester.takeException(), isNull);
  });
}

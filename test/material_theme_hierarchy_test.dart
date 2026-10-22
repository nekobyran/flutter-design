import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  test('opaque Material 3 theme keeps semantic surface hierarchy', () {
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
    );
    final scheme = theme.colorScheme;

    expect(theme.useMaterial3, isTrue);
    expect(theme.scaffoldBackgroundColor, scheme.surface);
    expect(scheme.surface.a, 1);
    expect(scheme.surfaceContainerLow.a, 1);
    expect(scheme.surfaceContainer.a, 1);
    expect(scheme.surfaceContainerHigh.a, 1);
    expect(scheme.surfaceContainerHighest.a, 1);
    expect(scheme.surfaceContainerLow, isNot(scheme.surfaceContainer));
    expect(scheme.surfaceContainer, isNot(scheme.surfaceContainerHigh));
    expect(scheme.surfaceContainerHigh, isNot(scheme.surfaceContainerHighest));
    expect(theme.cardTheme.elevation, 0);
    expect(theme.cardTheme.color, scheme.surfaceContainerLow);
  });

  test('Windows backdrop theme exposes ordered translucent surface layers', () {
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.dark,
      transparentWindow: true,
      windowsFontFallback: true,
    );
    final scheme = theme.colorScheme;

    // Backdrop alpha is scoped to the extension tokens: the Material scheme
    // stays fully opaque so an injected dynamic palette survives verbatim and
    // no widget inheriting `surfaceContainerLow` picks up a translucent role.
    // The scaffold layer itself paints nothing; the navigation shell's
    // `micaSurface` fill is the app's single main background layer.
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
    // `canvasColor` is the embedder surface behind the Flutter scene and the
    // default fill of a bare `Material`; in backdrop mode it must stay clear
    // too, or an opaque canvas paints over the DWM material exactly as an
    // opaque scaffold would.
    expect(theme.canvasColor, Colors.transparent);
    expect(theme.appBarTheme.backgroundColor?.a, closeTo(.72, .001));
    expect(scheme.surface.a, 1);
    expect(scheme.surfaceContainerLow.a, 1);
    expect(scheme.surfaceContainer.a, 1);
    expect(scheme.surfaceContainerHigh.a, 1);
    expect(scheme.surfaceContainerHighest.a, 1);
    final material = theme.extension<AppMaterialSurfaceTokens>()!;
    expect(material.micaSurface.a, closeTo(.42, .001));
    expect(material.acrylicOverlay.a, closeTo(.58, .001));
    final surfaces = theme.extension<AppSurfaceHierarchy>()!;
    expect(surfaces.navigationSurface.a, closeTo(.72, .001));

    expect(surfaces.overlaySurface.a, 1);
    expect(surfaces.overlaySurfaceHigh.a, 1);
    expect(theme.dialogTheme.backgroundColor?.a, 1);
    expect(theme.popupMenuTheme.color?.a, 1);
    final menuBackground = theme.menuTheme.style?.backgroundColor?.resolve({});
    expect(menuBackground?.a, 1);

    expect(
      theme.textTheme.bodyMedium?.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
    expect(
      theme.textTheme.labelMedium?.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
  });

  for (final brightness in Brightness.values) {
    test('desktop selected label contrast stays readable $brightness', () {
      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: brightness,
        platform: TargetPlatform.windows,
      );
      final roles = theme.extension<AppSurfaceHierarchy>()!;
      final a = roles.navigationSelectionSurface.computeLuminance();
      final b = roles.navigationSelectionForeground.computeLuminance();
      final contrast = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
      expect(contrast, greaterThanOrEqualTo(4.5));
      final mobile = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: brightness,
        platform: TargetPlatform.android,
      );
      final mobileRoles = mobile.extension<AppSurfaceHierarchy>()!;
      expect(
        mobileRoles.navigationSelectionSurface,
        mobile.colorScheme.secondaryContainer,
      );
      expect(
        mobileRoles.navigationSelectionForeground,
        mobile.colorScheme.onSecondaryContainer,
      );
    });
  }

  testWidgets(
    'Acrylic dialog stays opaque and blocks clicks from reaching the desktop layer',
    (tester) async {
      var backgroundTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: const Color(0xFF6750A4),
            brightness: Brightness.dark,
            transparentWindow: true,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => backgroundTaps += 1,
                child: Center(
                  child: FilledButton(
                    key: const ValueKey('open-acrylic-dialog'),
                    onPressed: () => showAppMaterialDialog<void>(
                      context,
                      barrierDismissible: false,
                      builder: (context) => const AlertDialog(
                        key: ValueKey('acrylic-opaque-dialog'),
                        title: Text('独立 Surface'),
                        content: Text('Acrylic 下不能透出桌面。'),
                      ),
                    ),
                    child: const Text('打开'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('open-acrylic-dialog')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      final theme = Theme.of(
        tester.element(find.byKey(const ValueKey('acrylic-opaque-dialog'))),
      );
      expect(theme.dialogTheme.backgroundColor?.a, 1);
      expect(theme.extension<AppSurfaceHierarchy>()!.overlaySurface.a, 1);

      await tester.tapAt(const Offset(12, 12));
      await tester.pump();
      expect(backgroundTaps, 0);
      expect(
        find.byKey(const ValueKey('acrylic-opaque-dialog')),
        findsOneWidget,
      );
    },
  );
}

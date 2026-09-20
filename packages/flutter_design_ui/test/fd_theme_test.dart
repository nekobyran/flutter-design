import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('theme keeps entity surfaces opaque and neutral', () {
    final theme = FdTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );

    expect(theme.colorScheme.surface.a, 1);
    expect(theme.inputDecorationTheme.fillColor?.a, 1);
    expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
    expect(theme.dividerTheme.thickness, 0);
  });

  test('backdrop mode keeps ColorScheme opaque and structural roots transparent', () {
    final theme = FdTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.dark,
      platform: TargetPlatform.windows,
      surfaceMode: FdSurfaceMode.backdrop,
    );
    final surfaces = theme.extension<FdSurfaceTheme>()!;

    expect(theme.colorScheme.surface.a, 1);
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
    expect(theme.canvasColor, Colors.transparent);
    expect(theme.appBarTheme.backgroundColor, Colors.transparent);
    expect(surfaces.surface.a, closeTo(.42, .001));
    expect(surfaces.containerHighest.a, closeTo(.82, .001));
  });

  test('Windows typography installs CJK-aware fallback stack', () {
    const input = TextTheme(bodyMedium: TextStyle(fontSize: 14));
    final output = FdTypography.applyPlatformFontStack(
      input,
      TargetPlatform.windows,
    );

    expect(output.bodyMedium?.fontFamily, FdTypography.windowsFamily);
    expect(
      output.bodyMedium?.fontFamilyFallback,
      equals(const <String>['Microsoft YaHei']),
    );
  });

  test('pixel grid snaps to physical pixels at fractional scale', () {
    expect(FdPixelGrid.snap(1, 1.25), 0.8);
    expect(FdPixelGrid.physicalPixel(1.25), 0.8);
    expect(FdPixelGrid.physicalPixel(double.nan), 1);
    expect(FdPixelGrid.snap(1.2, double.infinity), 1.2);
    expect(
      FdPixelGrid.snapRect(const Rect.fromLTWH(0.3, 0.3, 1, 1), 1.25),
      const Rect.fromLTRB(0, 0, 1.6, 1.6),
    );
  });
}

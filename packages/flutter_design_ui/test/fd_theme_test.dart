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
      contains('Microsoft YaHei UI'),
    );
  });

  test('pixel grid snaps to physical pixels at fractional scale', () {
    expect(FdPixelGrid.snap(1, 1.25), 0.8);
    expect(FdPixelGrid.physicalPixel(1.25), 0.8);
  });
}

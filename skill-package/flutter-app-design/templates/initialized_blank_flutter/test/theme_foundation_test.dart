import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/theme/app_pixel_grid.dart';
import 'package:initialized_blank_flutter/src/theme/app_theme.dart';
import 'package:initialized_blank_flutter/src/theme/app_typography.dart';

void main() {
  test('Windows host stays PerMonitorV2 DPI aware', () {
    final manifest = File('windows/runner/runner.exe.manifest').readAsStringSync();
    expect(manifest, contains('PerMonitorV2'));
  });

  test('fractional DPI utilities snap to physical pixels', () {
    expect(AppPixelGrid.physicalPixel(1.25), 0.8);
    expect(AppPixelGrid.snap(1, 1.25), 0.8);
    expect(AppPixelGrid.snap(1.2, 1.25), 1.6);
  });

  test('Windows typography has CJK system fallback', () {
    const input = TextTheme(bodyMedium: TextStyle(fontSize: 14));
    final output = AppTypography.applyPlatformFontStack(
      input,
      TargetPlatform.windows,
    );
    expect(output.bodyMedium?.fontFamily, 'Segoe UI');
    expect(output.bodyMedium?.fontFamilyFallback, contains('Microsoft YaHei UI'));
  });

  test('Material entities use opaque neutral surfaces', () {
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
    );
    expect(theme.inputDecorationTheme.fillColor?.a, 1);
    expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
  });
}

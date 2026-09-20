import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/theme/app_pixel_grid.dart';
import 'package:initialized_blank_flutter/src/theme/app_surface_theme.dart';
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
    expect(AppPixelGrid.physicalPixel(double.nan), 1);
    expect(AppPixelGrid.snap(1.2, double.infinity), 1.2);
    expect(
      AppPixelGrid.snapRect(const Rect.fromLTWH(0.3, 0.3, 1, 1), 1.25),
      const Rect.fromLTRB(0, 0, 1.6, 1.6),
    );
  });

  test('Windows typography has CJK system fallback', () {
    const input = TextTheme(bodyMedium: TextStyle(fontSize: 14));
    final output = AppTypography.applyPlatformFontStack(
      input,
      TargetPlatform.windows,
    );
    expect(output.bodyMedium?.fontFamily, 'Segoe UI');
    expect(output.bodyMedium?.fontFamilyFallback, equals(const <String>['Microsoft YaHei']));
  });

  test('Material entities use opaque neutral surfaces', () {
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.light,
    );
    expect(theme.colorScheme.surface.a, 1);
    expect(theme.inputDecorationTheme.fillColor?.a, 1);
    expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
    expect(theme.dividerTheme.thickness, 0);
  });

  test('backdrop mode keeps ColorScheme opaque and structural roots transparent', () {
    final theme = AppTheme.create(
      seedColor: const Color(0xFF6750A4),
      brightness: Brightness.dark,
      surfaceMode: AppSurfaceMode.backdrop,
    );
    final surfaces = theme.extension<AppSurfaceTheme>()!;

    expect(theme.colorScheme.surface.a, 1);
    expect(theme.scaffoldBackgroundColor, Colors.transparent);
    expect(theme.canvasColor, Colors.transparent);
    expect(theme.appBarTheme.backgroundColor, Colors.transparent);
    expect(surfaces.surface.a, closeTo(.42, .001));
    expect(surfaces.containerHighest.a, closeTo(.82, .001));
  });
}

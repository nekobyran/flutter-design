import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'fd_surface_theme.dart';
import 'fd_typography.dart';

abstract final class FdTheme {
  static ThemeData create({
    required Color seedColor,
    required Brightness brightness,
    bool neutralSurfaces = true,
    FdSurfaceMode surfaceMode = FdSurfaceMode.opaque,
    TargetPlatform? platform,
  }) {
    final baseTones = FlexTones.material(brightness);
    final tones = neutralSurfaces
        ? baseTones.monochromeSurfaces()
        : baseTones;
    final scheme = SeedColorScheme.fromSeeds(
      brightness: brightness,
      primaryKey: seedColor,
      tones: tones,
      respectMonochromeSeed: true,
      useExpressiveOnContainerColors: true,
    );

    final target = platform ?? defaultTargetPlatform;
    final surfaces = FdSurfaceTheme.fromScheme(scheme, surfaceMode);
    var theme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      canvasColor: surfaces.root,
      scaffoldBackgroundColor: surfaces.root,
      extensions: <ThemeExtension<dynamic>>[surfaces],
      appBarTheme: AppBarTheme(
        backgroundColor: surfaces.root,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaces.container,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaces.surface,
        indicatorColor: scheme.secondaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaces.containerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaces.containerHigh,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaces.containerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        // Flutter defines 0 as a one-physical-pixel hairline. This stays
        // crisp at Windows fractional DPI instead of becoming 1.25/1.5 px.
        thickness: 0,
      ),
      tooltipTheme: target == TargetPlatform.windows
          ? TooltipThemeData(
              textStyle: TextStyle(
                fontFamily: FdTypography.windowsFamily,
                fontFamilyFallback: FdTypography.windowsFallback,
                fontSize: 12,
                color: scheme.onInverseSurface,
              ),
            )
          : null,
    );

    theme = theme.copyWith(
      textTheme: FdTypography.applyPlatformFontStack(theme.textTheme, target),
      primaryTextTheme: FdTypography.applyPlatformFontStack(
        theme.primaryTextTheme,
        target,
      ),
    );
    return theme;
  }
}

import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_page_transitions.dart';
import 'app_surface_theme.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData create({
    required Color seedColor,
    required Brightness brightness,
    AppSurfaceMode surfaceMode = AppSurfaceMode.opaque,
  }) {
    final scheme = SeedColorScheme.fromSeeds(
      brightness: brightness,
      primaryKey: seedColor,
      tones: FlexTones.material(brightness).monochromeSurfaces(),
      respectMonochromeSeed: true,
      useExpressiveOnContainerColors: true,
    );
    final target = defaultTargetPlatform;
    final surfaces = AppSurfaceTheme.fromScheme(scheme, surfaceMode);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
        thickness: 0,
      ),
      tooltipTheme: target == TargetPlatform.windows
          ? TooltipThemeData(
              textStyle: TextStyle(
                fontFamily: AppTypography.windowsFamily,
                fontFamilyFallback: AppTypography.windowsFallback,
                fontSize: 12,
                color: scheme.onInverseSurface,
              ),
            )
          : null,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.windows: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.linux: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.macOS: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.iOS: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppIndependentPageTransitionsBuilder(),
        },
      ),
    );
    theme = theme.copyWith(
      textTheme: AppTypography.applyPlatformFontStack(theme.textTheme, target),
      primaryTextTheme: AppTypography.applyPlatformFontStack(
        theme.primaryTextTheme,
        target,
      ),
    );
    return theme;
  }
}

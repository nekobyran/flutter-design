import 'package:flutter/material.dart';

import 'app_page_transitions.dart';

@immutable
class AppSurfaceHierarchy extends ThemeExtension<AppSurfaceHierarchy> {
  const AppSurfaceHierarchy({
    required this.navigationSurface,
    required this.navigationOutline,
    required this.navigationSelectionSurface,
    required this.navigationSelectionForeground,
    required this.overlaySurface,
    required this.overlaySurfaceHigh,
  });

  final Color navigationSurface;
  final Color navigationOutline;
  final Color navigationSelectionSurface;
  final Color navigationSelectionForeground;
  final Color overlaySurface;
  final Color overlaySurfaceHigh;

  @override
  AppSurfaceHierarchy copyWith({
    Color? navigationSurface,
    Color? navigationOutline,
    Color? navigationSelectionSurface,
    Color? navigationSelectionForeground,
    Color? overlaySurface,
    Color? overlaySurfaceHigh,
  }) => AppSurfaceHierarchy(
    navigationSurface: navigationSurface ?? this.navigationSurface,
    navigationOutline: navigationOutline ?? this.navigationOutline,
    navigationSelectionSurface:
        navigationSelectionSurface ?? this.navigationSelectionSurface,
    navigationSelectionForeground:
        navigationSelectionForeground ?? this.navigationSelectionForeground,
    overlaySurface: overlaySurface ?? this.overlaySurface,
    overlaySurfaceHigh: overlaySurfaceHigh ?? this.overlaySurfaceHigh,
  );

  @override
  AppSurfaceHierarchy lerp(covariant AppSurfaceHierarchy? other, double t) {
    if (other == null) return this;
    return AppSurfaceHierarchy(
      navigationSurface: Color.lerp(
        navigationSurface,
        other.navigationSurface,
        t,
      )!,
      navigationOutline: Color.lerp(
        navigationOutline,
        other.navigationOutline,
        t,
      )!,
      navigationSelectionSurface: Color.lerp(
        navigationSelectionSurface,
        other.navigationSelectionSurface,
        t,
      )!,
      navigationSelectionForeground: Color.lerp(
        navigationSelectionForeground,
        other.navigationSelectionForeground,
        t,
      )!,
      overlaySurface: Color.lerp(overlaySurface, other.overlaySurface, t)!,

      overlaySurfaceHigh: Color.lerp(
        overlaySurfaceHigh,
        other.overlaySurfaceHigh,
        t,
      )!,
    );
  }
}

abstract final class AppTheme {
  static const windowsFontFallback = <String>['Microsoft YaHei'];

  static TextStyle? _withWindowsFallback(TextStyle? style) {
    return style?.copyWith(fontFamilyFallback: windowsFontFallback);
  }

  static TextTheme _withWindowsFontFallback(TextTheme textTheme) {
    return textTheme.copyWith(
      displayLarge: _withWindowsFallback(textTheme.displayLarge),
      displayMedium: _withWindowsFallback(textTheme.displayMedium),
      displaySmall: _withWindowsFallback(textTheme.displaySmall),
      headlineLarge: _withWindowsFallback(textTheme.headlineLarge),
      headlineMedium: _withWindowsFallback(textTheme.headlineMedium),
      headlineSmall: _withWindowsFallback(textTheme.headlineSmall),
      titleLarge: _withWindowsFallback(textTheme.titleLarge),
      titleMedium: _withWindowsFallback(textTheme.titleMedium),
      titleSmall: _withWindowsFallback(textTheme.titleSmall),
      bodyLarge: _withWindowsFallback(textTheme.bodyLarge),
      bodyMedium: _withWindowsFallback(textTheme.bodyMedium),
      bodySmall: _withWindowsFallback(textTheme.bodySmall),
      labelLarge: _withWindowsFallback(textTheme.labelLarge),
      labelMedium: _withWindowsFallback(textTheme.labelMedium),
      labelSmall: _withWindowsFallback(textTheme.labelSmall),
    );
  }

  static ThemeData create({
    required Color seedColor,
    required Brightness brightness,
    bool transparentWindow = false,
    bool windowsFontFallback = false,
  }) {
    final opaqueScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final scheme = transparentWindow
        ? opaqueScheme.copyWith(
            surface: opaqueScheme.surface.withValues(alpha: .42),
            surfaceContainerLowest: opaqueScheme.surfaceContainerLowest
                .withValues(alpha: .42),
            surfaceContainerLow: opaqueScheme.surfaceContainerLow.withValues(
              alpha: .52,
            ),
            surfaceContainer: opaqueScheme.surfaceContainer.withValues(
              alpha: .62,
            ),
            surfaceContainerHigh: opaqueScheme.surfaceContainerHigh.withValues(
              alpha: .72,
            ),
            surfaceContainerHighest: opaqueScheme.surfaceContainerHighest
                .withValues(alpha: .82),
          )
        : opaqueScheme;
    final surfaceHierarchy = AppSurfaceHierarchy(
      navigationSurface: transparentWindow
          ? opaqueScheme.surfaceContainerLow.withValues(alpha: .72)
          : opaqueScheme.surfaceContainerLow,
      navigationOutline: transparentWindow
          ? opaqueScheme.outlineVariant.withValues(alpha: .72)
          : opaqueScheme.outlineVariant,
      navigationSelectionSurface: transparentWindow
          ? opaqueScheme.secondaryContainer.withValues(alpha: .86)
          : opaqueScheme.secondaryContainer,
      navigationSelectionForeground: opaqueScheme.onSecondaryContainer,
      overlaySurface: opaqueScheme.surfaceContainerHigh,
      overlaySurfaceHigh: opaqueScheme.surfaceContainerHighest,
    );

    final overlayShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    final theme = ThemeData(
      useMaterial3: true,

      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: transparentWindow
          ? Colors.transparent
          : scheme.surface,
      canvasColor: transparentWindow ? Colors.transparent : scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: transparentWindow
            ? Colors.transparent
            : scheme.surface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceHierarchy.navigationSurface,
        indicatorColor: surfaceHierarchy.navigationSelectionSurface,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? surfaceHierarchy.navigationSelectionForeground
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceHierarchy.navigationSurface,
        indicatorColor: surfaceHierarchy.navigationSelectionSurface,
        selectedIconTheme: IconThemeData(
          color: surfaceHierarchy.navigationSelectionForeground,
        ),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surfaceHierarchy.overlaySurface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceHierarchy.overlaySurface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            surfaceHierarchy.overlaySurface,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(overlayShape),
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: transparentWindow
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHighest.withValues(alpha: .58),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .7),
        thickness: 1,
      ),

      extensions: <ThemeExtension<dynamic>>[surfaceHierarchy],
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
    return windowsFontFallback
        ? theme.copyWith(textTheme: _withWindowsFontFallback(theme.textTheme))
        : theme;
  }
}

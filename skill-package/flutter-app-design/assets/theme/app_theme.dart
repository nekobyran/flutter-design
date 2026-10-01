import 'package:flutter/material.dart';

import 'app_page_transitions.dart';

@immutable
class AppMaterialSurfaceTokens
    extends ThemeExtension<AppMaterialSurfaceTokens> {
  const AppMaterialSurfaceTokens({
    required this.acrylicOverlay,
    required this.micaSurface,
    required this.elevatedSurface,
  });

  final Color acrylicOverlay;
  final Color micaSurface;
  final Color elevatedSurface;

  @override
  AppMaterialSurfaceTokens copyWith({
    Color? acrylicOverlay,
    Color? micaSurface,
    Color? elevatedSurface,
  }) => AppMaterialSurfaceTokens(
    acrylicOverlay: acrylicOverlay ?? this.acrylicOverlay,
    micaSurface: micaSurface ?? this.micaSurface,
    elevatedSurface: elevatedSurface ?? this.elevatedSurface,
  );

  @override
  AppMaterialSurfaceTokens lerp(
    covariant AppMaterialSurfaceTokens? other,
    double t,
  ) {
    if (other == null) return this;
    return AppMaterialSurfaceTokens(
      acrylicOverlay: Color.lerp(acrylicOverlay, other.acrylicOverlay, t)!,
      micaSurface: Color.lerp(micaSurface, other.micaSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
    );
  }
}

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
    ColorScheme? colorScheme,
    bool transparentWindow = false,
    bool windowsFontFallback = false,
  }) {
    // An injected scheme is the OS dynamic palette and is adopted verbatim:
    // roles are not re-derived from the seed, not harmonized against it, and
    // never re-alphad, so the platform hierarchy survives exactly as the
    // system produced it. The palette's own brightness wins.
    final scheme =
        colorScheme ??
        ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
    final resolvedBrightness = colorScheme?.brightness ?? brightness;
    final materialSurfaceTokens = AppMaterialSurfaceTokens(
      acrylicOverlay: transparentWindow
          ? scheme.surfaceContainerLow.withValues(alpha: .58)
          : scheme.surfaceContainerLow,
      micaSurface: transparentWindow
          ? scheme.surface.withValues(alpha: .42)
          : scheme.surface,
      // Elevated surfaces carry painted content (cards, menus, dialogs), so
      // they stay fully opaque above the backdrop layer.
      elevatedSurface: scheme.surfaceContainerHigh,
    );
    // The scaffold layer paints nothing in backdrop mode: the window material
    // sits behind it and the navigation shell's own `micaSurface` fill is the
    // app's single main background layer. Pushed routes still get an opaque
    // underlay from the page transition.
    final rootSurface = transparentWindow ? Colors.transparent : scheme.surface;
    final surfaceHierarchy = AppSurfaceHierarchy(
      navigationSurface: transparentWindow
          ? scheme.surfaceContainerLow.withValues(alpha: .72)
          : materialSurfaceTokens.acrylicOverlay,
      navigationOutline: transparentWindow
          ? scheme.outlineVariant.withValues(alpha: .72)
          : scheme.outlineVariant,
      // Selection surfaces carry the selected label and icon; they stay opaque
      // so contrast survives the backdrop.
      navigationSelectionSurface: scheme.secondaryContainer,
      navigationSelectionForeground: scheme.onSecondaryContainer,
      // Overlay surfaces back menus and dialogs, which always paint over
      // content, so they never take backdrop alpha.
      overlaySurface: scheme.surfaceContainerHigh,
      overlaySurfaceHigh: scheme.surfaceContainerHighest,
    );

    final overlayShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    final theme = ThemeData(
      useMaterial3: true,

      brightness: resolvedBrightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: rootSurface,
      // `canvasColor` is the default fill of a bare `Material` (drawers, side
      // sheets): content surfaces, never backdrop layers, so it stays opaque.
      canvasColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceHierarchy.navigationSurface,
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
        // Filled fields must stay opaque: a translucent fill would let the
        // text and the surface behind it bleed through each other.
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .7),
        thickness: 1,
      ),

      extensions: <ThemeExtension<dynamic>>[
        surfaceHierarchy,
        materialSurfaceTokens,
      ],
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

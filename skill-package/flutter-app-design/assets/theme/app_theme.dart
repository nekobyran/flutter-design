import 'package:flutter/material.dart';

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

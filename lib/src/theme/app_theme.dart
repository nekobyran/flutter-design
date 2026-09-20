import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';

abstract final class AppTheme {
  static ThemeData create({
    required Color seedColor,
    required Brightness brightness,
    FdSurfaceMode surfaceMode = FdSurfaceMode.opaque,
  }) {
    final base = FdTheme.create(
      seedColor: seedColor,
      brightness: brightness,
      neutralSurfaces: true,
      surfaceMode: surfaceMode,
    );
    return base.copyWith(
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
  }
}

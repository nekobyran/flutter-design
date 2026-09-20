import 'package:flutter/material.dart';

enum FdSurfaceMode { opaque, backdrop }

@immutable
class FdSurfaceTheme extends ThemeExtension<FdSurfaceTheme> {
  const FdSurfaceTheme({
    required this.mode,
    required this.root,
    required this.surface,
    required this.containerLow,
    required this.container,
    required this.containerHigh,
    required this.containerHighest,
  });

  factory FdSurfaceTheme.fromScheme(
    ColorScheme scheme,
    FdSurfaceMode mode,
  ) {
    if (mode == FdSurfaceMode.opaque) {
      return FdSurfaceTheme(
        mode: mode,
        root: scheme.surface,
        surface: scheme.surface,
        containerLow: scheme.surfaceContainerLow,
        container: scheme.surfaceContainer,
        containerHigh: scheme.surfaceContainerHigh,
        containerHighest: scheme.surfaceContainerHighest,
      );
    }
    return FdSurfaceTheme(
      mode: mode,
      root: Colors.transparent,
      surface: scheme.surface.withValues(alpha: .42),
      containerLow: scheme.surfaceContainerLow.withValues(alpha: .52),
      container: scheme.surfaceContainer.withValues(alpha: .62),
      containerHigh: scheme.surfaceContainerHigh.withValues(alpha: .72),
      containerHighest: scheme.surfaceContainerHighest.withValues(alpha: .82),
    );
  }

  final FdSurfaceMode mode;
  final Color root;
  final Color surface;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;

  bool get isBackdrop => mode == FdSurfaceMode.backdrop;

  static FdSurfaceTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<FdSurfaceTheme>() ??
        FdSurfaceTheme.fromScheme(theme.colorScheme, FdSurfaceMode.opaque);
  }

  @override
  FdSurfaceTheme copyWith({
    FdSurfaceMode? mode,
    Color? root,
    Color? surface,
    Color? containerLow,
    Color? container,
    Color? containerHigh,
    Color? containerHighest,
  }) {
    return FdSurfaceTheme(
      mode: mode ?? this.mode,
      root: root ?? this.root,
      surface: surface ?? this.surface,
      containerLow: containerLow ?? this.containerLow,
      container: container ?? this.container,
      containerHigh: containerHigh ?? this.containerHigh,
      containerHighest: containerHighest ?? this.containerHighest,
    );
  }

  @override
  FdSurfaceTheme lerp(covariant FdSurfaceTheme? other, double t) {
    if (other == null) return this;
    return FdSurfaceTheme(
      mode: t < .5 ? mode : other.mode,
      root: Color.lerp(root, other.root, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      containerLow: Color.lerp(containerLow, other.containerLow, t)!,
      container: Color.lerp(container, other.container, t)!,
      containerHigh: Color.lerp(containerHigh, other.containerHigh, t)!,
      containerHighest: Color.lerp(containerHighest, other.containerHighest, t)!,
    );
  }
}

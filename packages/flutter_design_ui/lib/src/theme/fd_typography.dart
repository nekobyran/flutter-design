import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

abstract final class FdTypography {
  static const String windowsFamily = 'Segoe UI';

  static const List<String> windowsFallback = <String>[
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'Microsoft JhengHei UI',
    'Microsoft JhengHei',
    'Yu Gothic UI',
    'Meiryo UI',
    'Noto Sans CJK SC',
    'Noto Sans CJK TC',
    'Noto Sans CJK JP',
  ];

  static TextTheme applyPlatformFontStack(
    TextTheme theme, [
    TargetPlatform? platform,
  ]) {
    final target = platform ?? defaultTargetPlatform;
    if (target != TargetPlatform.windows) {
      return theme;
    }

    TextStyle? apply(TextStyle? style) => style?.copyWith(
      fontFamily: windowsFamily,
      fontFamilyFallback: windowsFallback,
    );

    return theme.copyWith(
      displayLarge: apply(theme.displayLarge),
      displayMedium: apply(theme.displayMedium),
      displaySmall: apply(theme.displaySmall),
      headlineLarge: apply(theme.headlineLarge),
      headlineMedium: apply(theme.headlineMedium),
      headlineSmall: apply(theme.headlineSmall),
      titleLarge: apply(theme.titleLarge),
      titleMedium: apply(theme.titleMedium),
      titleSmall: apply(theme.titleSmall),
      bodyLarge: apply(theme.bodyLarge),
      bodyMedium: apply(theme.bodyMedium),
      bodySmall: apply(theme.bodySmall),
      labelLarge: apply(theme.labelLarge),
      labelMedium: apply(theme.labelMedium),
      labelSmall: apply(theme.labelSmall),
    );
  }
}

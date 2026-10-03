import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/theme/app_theme.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

const Color _seedColor = Color(0xFF6750A4);

const List<TargetPlatform> _desktopPlatforms = <TargetPlatform>[
  TargetPlatform.windows,
  TargetPlatform.linux,
  TargetPlatform.macOS,
];

const List<TargetPlatform> _touchPlatforms = <TargetPlatform>[
  TargetPlatform.android,
  TargetPlatform.iOS,
  TargetPlatform.fuchsia,
];

void main() {
  setUp(() {
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('desktop platforms use compact density and the 0.875 type ramp', () {
    expect(AppUiTokens.desktopDensityScale, 0.875);

    for (final platform in _desktopPlatforms) {
      debugDefaultTargetPlatformOverride = platform;

      for (final brightness in Brightness.values) {
        final theme = AppTheme.create(
          seedColor: _seedColor,
          brightness: brightness,
        );
        final geometry = Typography.material2021(
          platform: platform,
          colorScheme: theme.colorScheme,
        ).englishLike;
        final localized = ThemeData.localize(
          theme,
          theme.typography.geometryThemeFor(ScriptCategory.englishLike),
        );

        expect(
          theme.visualDensity,
          VisualDensity.compact,
          reason: '$platform must tighten control metrics',
        );
        expect(
          localized.textTheme.bodyMedium?.fontSize,
          closeTo(
            geometry.bodyMedium!.fontSize! * AppUiTokens.desktopDensityScale,
            .001,
          ),
          reason: 'bodyMedium must shrink on $platform',
        );
        expect(
          localized.textTheme.titleLarge?.fontSize,
          closeTo(
            geometry.titleLarge!.fontSize! * AppUiTokens.desktopDensityScale,
            .001,
          ),
          reason: 'titleLarge must shrink on $platform',
        );
        expect(
          localized.textTheme.labelSmall?.fontSize,
          closeTo(
            geometry.labelSmall!.fontSize! * AppUiTokens.desktopDensityScale,
            .001,
          ),
          reason: 'labelSmall must shrink on $platform',
        );
      }
    }
  });

  test('desktop themes keep brightness-appropriate text colors', () {
    for (final platform in _desktopPlatforms) {
      debugDefaultTargetPlatformOverride = platform;

      for (final brightness in Brightness.values) {
        final theme = AppTheme.create(
          seedColor: _seedColor,
          brightness: brightness,
        );
        final localized = ThemeData.localize(
          theme,
          theme.typography.geometryThemeFor(ScriptCategory.englishLike),
        );

        expect(
          localized.textTheme.bodyMedium?.color,
          theme.colorScheme.onSurface,
          reason: '$platform $brightness body text must stay readable',
        );
        expect(
          localized.textTheme.labelLarge?.color,
          theme.colorScheme.onSurface,
          reason: '$platform $brightness label text must stay readable',
        );
      }
    }
  });

  test('web desktop UA gets desktop density while mobile UA does not', () {
    const desktopUa =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 Chrome/140.0 Safari/537.36';
    const mobileUa =
        'Mozilla/5.0 (Linux; Android 15; Pixel 9) '
        'AppleWebKit/537.36 Chrome/140.0 Mobile Safari/537.36';

    expect(
      AppTheme.usesDesktopDensity(
        isWeb: true,
        platform: TargetPlatform.android,
        webUserAgent: desktopUa,
      ),
      isTrue,
    );
    expect(
      AppTheme.usesDesktopDensity(
        isWeb: true,
        platform: TargetPlatform.windows,
        webUserAgent: mobileUa,
      ),
      isFalse,
    );
  });
  test('touch platforms keep standard density and the default text theme', () {
    for (final platform in _touchPlatforms) {
      debugDefaultTargetPlatformOverride = platform;
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
      );
      final geometry = Typography.material2021(
        platform: platform,
        colorScheme: theme.colorScheme,
      ).englishLike;
      final localized = ThemeData.localize(
        theme,
        theme.typography.geometryThemeFor(ScriptCategory.englishLike),
      );

      expect(theme.visualDensity, VisualDensity.standard);
      expect(
        localized.textTheme.bodyMedium?.fontSize,
        geometry.bodyMedium?.fontSize,
        reason: '$platform must keep the default type geometry',
      );
      expect(
        localized.textTheme.titleLarge?.fontSize,
        geometry.titleLarge?.fontSize,
        reason: '$platform must keep the default title geometry',
      );
    }
  });
}

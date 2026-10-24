import 'package:flutter/material.dart';

import '../shared/platform/app_platform_profile.dart';

/// Desktop working-density strategy shared by [AppTheme] and the adaptive
/// navigation widgets.
///
/// The text roles follow a compact IDE scale: ordinary working text is 13dp on
/// an 18dp line, supporting text is 12dp on 16dp, and only page headings stay
/// at or above 18dp. Sizes are logical dp, so the platform text scaler and the
/// display pixel ratio still apply on top. Rows measure their labels and grow
/// under a larger text preference instead of clipping.
///
/// [AppTheme] applies this ramp automatically on Windows, Linux, macOS and
/// desktop Web. Touch platforms keep the Material type scale and their larger
/// hit targets.
abstract final class AppDesktopDensity {
  /// Page-body emphasis, used for introductory prose and primary content.
  static const double bodyLargeFontSize = 14;
  static const double bodyLargeLineHeight = 20;

  /// Default working text (`bodyMedium`).
  static const double bodyFontSize = 13;
  static const double bodyLineHeight = 18;

  /// Captions, metadata and other supporting text.
  static const double supportingFontSize = 12;
  static const double supportingLineHeight = 16;

  /// Section and toolbar headings.
  static const double titleLargeFontSize = 18;
  static const double titleLargeLineHeight = 24;

  /// Page headings.
  static const double headingFontSize = 20;
  static const double headingLineHeight = 28;

  /// Large display text.
  static const double displayFontSize = 28;
  static const double displayLineHeight = 36;
  static const double heroFontSize = 40;
  static const double heroLineHeight = 52;

  /// Minimum height of one plain desktop navigation or list row. Rows with a
  /// subtitle or a larger text preference grow past this value.
  static const double compactRowMinHeight = 28;

  /// Vertical inset reserved around a single navigation label when the row
  /// height is measured, so 13dp text on an 18dp line keeps a 28dp row.
  static const double navigationTextInset = 10;
}

abstract final class AppUiTokens {
  static const double desktopSidebarCompactWidth = 196;
  static const double desktopSidebarExpandedWidth = 224;
  static const double desktopSidebarMinWidth = 160;
  static const double desktopSidebarMaxWidth = 480;
  static const double desktopSidebarIconOnlyWidth = 60;
  static const double desktopWideBreakpoint = 1200;
  static const double desktopPaneBreakpoint = 720;
  static const double desktopSurfaceRadius = 10;
  static const double desktopItemMinHeight = 32;
  static const double desktopPaneHeaderHeight = 40;
  static const double desktopPaneHeaderSubtitleHeight = 56;
  static const double desktopHeaderLeadingSize = 32;
  static const double desktopCategoryBarHeight = 40;
  static const EdgeInsets desktopSettingsPadding = EdgeInsets.fromLTRB(
    16,
    16,
    16,
    24,
  );
  static const double desktopSettingsSectionGap = 16;

  static bool usesDesktopLayout(BuildContext context) =>
      AppPlatformProfile.usesDesktopLayout(
        platform: Theme.of(context).platform,
      );

  static double desktopSidebarWidthFor(double windowWidth) =>
      windowWidth >= desktopWideBreakpoint
      ? desktopSidebarExpandedWidth
      : desktopSidebarCompactWidth;

  static const double windowsTitleBarHeight = 32;
  static const double windowsCaptionButtonWidth = 46;
  static const double windowsCaptionButtonsWidth =
      windowsCaptionButtonWidth * 3;
  static const double windowsMinimumWidth = 720;
  static const double windowsMinimumHeight = 560;
  static const double windowsDefaultWidth = 1301;
  static const double windowsDefaultHeight = 855;

  /// Minimum height of one plain desktop list or navigation row.
  static const double desktopCompactRowMinHeight =
      AppDesktopDensity.compactRowMinHeight;

  /// Native platforms that get the compact desktop density. Web desktop/mobile
  /// classification is owned by [AppPlatformProfile].
  static const Set<TargetPlatform> desktopPlatforms =
      AppPlatformProfile.nativeDesktopPlatforms;
}

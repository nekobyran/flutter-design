import 'package:flutter/material.dart';

import '../shared/platform/app_platform_profile.dart';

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
    12,
    16,
    24,
  );
  static const double desktopSettingsSectionGap = 12;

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

  /// Native platforms that get the compact desktop density. Web desktop/mobile
  /// classification is owned by [AppPlatformProfile].
  static const Set<TargetPlatform> desktopPlatforms =
      AppPlatformProfile.nativeDesktopPlatforms;
}

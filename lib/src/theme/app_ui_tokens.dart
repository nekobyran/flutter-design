import 'package:flutter/foundation.dart';

abstract final class AppUiTokens {
  static const double windowsTitleBarHeight = 32;
  static const double windowsCaptionButtonWidth = 46;
  static const double windowsCaptionButtonsWidth =
      windowsCaptionButtonWidth * 3;
  static const double windowsMinimumWidth = 720;
  static const double windowsMinimumHeight = 560;
  static const double windowsDefaultWidth = 1301;
  static const double windowsDefaultHeight = 855;

  /// Multiplier applied to the Material type ramp on desktop platforms.
  ///
  /// Desktop windows sit closer to the eye and carry denser text than a phone,
  /// so the default ramp reads oversized. 0.875 trims one eighth off every
  /// role while keeping the ramp's internal ratios intact.
  static const double desktopDensityScale = 0.875;

  /// Platforms that get the compact desktop density.
  static const Set<TargetPlatform> desktopPlatforms = <TargetPlatform>{
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.macOS,
  };
}

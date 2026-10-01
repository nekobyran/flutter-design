abstract final class AppUiTokens {
  /// Desktop-only density factor applied to the Material 2021 text theme.
  ///
  /// Desktop pointer input does not need the generous touch-sized rhythm that
  /// Material defaults assume, so the whole type ramp is scaled down by this
  /// factor while every style keeps its relative proportions.
  static const double desktopDensityScale = 0.875;

  static const double windowsTitleBarHeight = 32;
  static const double windowsCaptionButtonWidth = 46;
  static const double windowsCaptionButtonsWidth =
      windowsCaptionButtonWidth * 3;
  static const double windowsMinimumWidth = 720;
  static const double windowsMinimumHeight = 560;
  static const double windowsDefaultWidth = 1301;
  static const double windowsDefaultHeight = 855;
}

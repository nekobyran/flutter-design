import 'package:flutter/foundation.dart' show TargetPlatform, kIsWeb;

import 'web_user_agent_stub.dart'
    if (dart.library.js_interop) 'web_user_agent_web.dart';

enum AppWebDeviceClass { desktop, mobile }

/// Central platform presentation policy shared by adaptive navigation and theme
/// density. Native platforms use their Flutter target platform; Web uses the
/// browser User-Agent as the product contract requires.
abstract final class AppPlatformProfile {
  static const Set<TargetPlatform> nativeDesktopPlatforms = <TargetPlatform>{
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.macOS,
  };

  static const List<String> _mobileUserAgentMarkers = <String>[
    'android',
    'iphone',
    'ipad',
    'ipod',
    'windows phone',
    'iemobile',
    'mobile',
    'opera mini',
    'opera mobi',
    'blackberry',
    'bb10',
    'webos',
    'silk/',
  ];

  static AppWebDeviceClass classifyWebUserAgent(String userAgent) {
    final normalized = userAgent.toLowerCase();
    for (final marker in _mobileUserAgentMarkers) {
      if (normalized.contains(marker)) return AppWebDeviceClass.mobile;
    }
    return AppWebDeviceClass.desktop;
  }

  static bool usesDesktopLayout({
    required TargetPlatform platform,
    bool? isWeb,
    String? webUserAgent,
  }) {
    if (isWeb ?? kIsWeb) {
      return classifyWebUserAgent(webUserAgent ?? currentWebUserAgent()) ==
          AppWebDeviceClass.desktop;
    }
    return nativeDesktopPlatforms.contains(platform);
  }
}

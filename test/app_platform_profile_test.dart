import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/platform/app_platform_profile.dart';

const _desktopWindowsUa =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0.0.0 Safari/537.36';
const _desktopMacUa =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Safari/605.1.15';
const _androidPhoneUa =
    'Mozilla/5.0 (Linux; Android 15; Pixel 9 Pro) '
    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Mobile Safari/537.36';
const _androidTabletUa =
    'Mozilla/5.0 (Linux; Android 15; Pixel Tablet) '
    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Safari/537.36';
const _iphoneUa =
    'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) '
    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1';
const _ipadDesktopModeUa =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15) '
    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1';

void main() {
  test('classifies desktop browser user agents as desktop', () {
    for (final userAgent in <String>[_desktopWindowsUa, _desktopMacUa]) {
      expect(
        AppPlatformProfile.classifyWebUserAgent(userAgent),
        AppWebDeviceClass.desktop,
      );
    }
  });

  test('classifies phone and tablet user agents as mobile', () {
    for (final userAgent in <String>[
      _androidPhoneUa,
      _androidTabletUa,
      _iphoneUa,
      _ipadDesktopModeUa,
    ]) {
      expect(
        AppPlatformProfile.classifyWebUserAgent(userAgent),
        AppWebDeviceClass.mobile,
      );
    }
  });

  test(
    'web user agent overrides Flutter targetPlatform presentation hints',
    () {
      expect(
        AppPlatformProfile.usesDesktopLayout(
          isWeb: true,
          platform: TargetPlatform.android,
          webUserAgent: _desktopWindowsUa,
        ),
        isTrue,
      );
      expect(
        AppPlatformProfile.usesDesktopLayout(
          isWeb: true,
          platform: TargetPlatform.windows,
          webUserAgent: _iphoneUa,
        ),
        isFalse,
      );
    },
  );

  test('native platforms keep native desktop and touch semantics', () {
    expect(
      AppPlatformProfile.usesDesktopLayout(
        isWeb: false,
        platform: TargetPlatform.windows,
      ),
      isTrue,
    );
    expect(
      AppPlatformProfile.usesDesktopLayout(
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      isFalse,
    );
  });
}

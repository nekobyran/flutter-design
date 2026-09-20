import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/shared/window_chrome.dart';
import 'package:initialized_blank_flutter/src/theme/app_ui_tokens.dart';

void main() {
  testWidgets('Windows content extends behind the custom title bar', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      double? topPadding;
      await tester.pumpWidget(
        MaterialApp(
          home: WindowChrome(
            title: 'Template',
            titleIcon: Icons.window_rounded,
            child: Builder(
              builder: (context) {
                topPadding = MediaQuery.paddingOf(context).top;
                return const ColoredBox(
                  key: ValueKey('template-window-content'),
                  color: Colors.black,
                );
              },
            ),
          ),
        ),
      );

      expect(
        tester
            .getRect(find.byKey(const ValueKey('template-window-content')))
            .top,
        0,
      );
      expect(topPadding, AppUiTokens.windowsTitleBarHeight);
      expect(
        tester
            .getRect(find.byKey(const ValueKey('windows-custom-titlebar')))
            .top,
        0,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('template Windows host owns Acrylic capability and fallback', () {
    final contract =
        File('windows/runner/windows_shell_contract.h').readAsStringSync();
    final backdrop =
        File('windows/runner/windows_backdrop_controller.cpp').readAsStringSync();
    final host = File('windows/runner/win32_window.cpp').readAsStringSync();
    final flutterHost =
        File('windows/runner/flutter_window.cpp').readAsStringSync();
    final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();

    expect(contract, contains('app/windows_backdrop'));
    expect(backdrop, contains('DWMWA_SYSTEMBACKDROP_TYPE'));
    expect(backdrop, contains('kDwmSystemBackdropTransientWindow'));
    expect(backdrop, contains('DwmIsCompositionEnabled'));
    expect(backdrop, contains('SPI_GETHIGHCONTRAST'));
    expect(backdrop, contains('SM_REMOTESESSION'));
    expect(backdrop, contains('PersistRequestedPreference(true)'));
    expect(host, contains('std::lround'));
    expect(host, contains('case WM_THEMECHANGED:'));
    expect(host, contains('case WM_SETTINGCHANGE:'));
    expect(host, contains('case WM_DWMCOMPOSITIONCHANGED:'));
    expect(flutterHost, contains('windows_shell::kBackdropChannel'));
    expect(flutterHost, contains('SetBackdropRequested(*enabled)'));
    expect(cmake, contains('windows_backdrop_controller.cpp'));
  });

  test('native host suppresses the Windows caption frame', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    expect(native, contains('WS_OVERLAPPEDWINDOW & ~WS_CAPTION'));
    expect(native, contains('case WM_NCPAINT:'));
    expect(native, contains('case WM_NCUAHDRAWCAPTION:'));
    expect(native, contains('case WM_NCUAHDRAWFRAME:'));
    expect(native, contains('return 0;'));
  });
}

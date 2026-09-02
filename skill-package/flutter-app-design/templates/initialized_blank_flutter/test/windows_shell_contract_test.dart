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

  test('native host suppresses the Windows caption frame', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    expect(native, contains('WS_OVERLAPPEDWINDOW & ~WS_CAPTION'));
    expect(native, contains('case WM_NCPAINT:'));
    expect(native, contains('case WM_NCUAHDRAWCAPTION:'));
    expect(native, contains('case WM_NCUAHDRAWFRAME:'));
    expect(native, contains('return 0;'));
  });
}

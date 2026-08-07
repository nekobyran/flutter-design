import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/window_chrome.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  testWidgets('Windows chrome reserves the native-aligned caption strip', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: WindowChrome(
            child: ColoredBox(
              key: ValueKey('window-content'),
              color: Colors.black,
            ),
          ),
        ),
      );

      final titleBarFinder = find.byKey(
        const ValueKey('windows-custom-titlebar'),
      );
      final titleRect = tester.getRect(titleBarFinder);
      final titleBar = tester.widget<Container>(titleBarFinder);
      final contentRect = tester.getRect(
        find.byKey(const ValueKey('window-content')),
      );
      final captionRect = tester.getRect(
        find.byKey(const ValueKey('windows-caption-visuals')),
      );

      expect(titleRect.top, 0);
      expect(titleRect.height, AppUiTokens.windowsTitleBarHeight);
      expect(titleBar.decoration, isNull);
      expect(contentRect.top, AppUiTokens.windowsTitleBarHeight);
      expect(captionRect.width, AppUiTokens.windowsCaptionButtonsWidth);
      for (var id = 1; id <= 3; id++) {
        expect(
          find.byKey(ValueKey('windows-caption-button-$id')),
          findsOneWidget,
        );
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('non-Windows targets do not receive desktop window chrome', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        const MaterialApp(home: WindowChrome(child: Text('content'))),
      );

      expect(find.text('content'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('windows-custom-titlebar')),
        findsNothing,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  test('native host keeps Windows caption and resize contracts', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    final host = File('windows/runner/flutter_window.cpp').readAsStringSync();

    for (final contract in [
      'kTitleBarLogicalHeight = 32',
      'kCaptionButtonLogicalWidth = 46',
      'kMinimumWindowLogicalWidth = 720',
      'kMinimumWindowLogicalHeight = 560',
      'HitTestResizeBorder',
      'HTMINBUTTON',
      'HTMAXBUTTON',
      'HTCLOSE',
      'HTCAPTION',
      'WM_NCCALCSIZE',
      'WM_GETMINMAXINFO',
      'WM_NCRBUTTONUP',
      'TrackPopupMenu',
      'DwmExtendFrameIntoClientArea',
      'DWMWA_WINDOW_CORNER_PREFERENCE',
    ]) {
      expect(native, contains(contract), reason: 'missing $contract');
    }
    expect(host, contains('luma/window_caption_visuals'));
    expect(host, contains('IsZoomed(GetHandle())'));
  });
}

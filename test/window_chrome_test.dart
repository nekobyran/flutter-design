import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/window_chrome.dart';
import 'package:flutter_design/src/shared/windows_app_shell.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  testWidgets(
    'Windows chrome overlays content and injects a caption safe area',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: WindowChrome(
              title: 'Reusable App',
              titleIcon: Icons.window_rounded,
              child: Builder(
                builder: (context) => ColoredBox(
                  key: const ValueKey('window-content'),
                  color: Colors.black,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Text(
                      'top=${MediaQuery.paddingOf(context).top}',
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final titleBarFinder = find.byKey(
          const ValueKey('windows-custom-titlebar'),
        );
        final titleRect = tester.getRect(titleBarFinder);
        final contentRect = tester.getRect(
          find.byKey(const ValueKey('window-content')),
        );
        final captionRect = tester.getRect(
          find.byKey(const ValueKey('windows-caption-visuals')),
        );

        expect(find.text('Reusable App'), findsOneWidget);
        expect(titleRect.top, 0);
        expect(titleRect.height, AppUiTokens.windowsTitleBarHeight);
        expect(contentRect.top, 0);
        expect(
          find.text('top=${AppUiTokens.windowsTitleBarHeight}'),
          findsOneWidget,
        );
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
    },
  );

  testWidgets('non-Windows targets do not receive desktop window chrome', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: WindowChrome(
            title: 'Reusable App',
            titleIcon: Icons.window_rounded,
            child: Text('content'),
          ),
        ),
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

  testWidgets('shared Windows shell consumes Escape one layer at a time', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    var transientOpen = true;
    var rootEscapeCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        builder: (context, child) => AppWindowsShell(
          navigatorKey: navigatorKey,
          title: 'Reusable App',
          closeTopTransientLayer: () {
            if (!transientOpen) return false;
            transientOpen = false;
            return true;
          },
          onRootEscape: () => rootEscapeCount += 1,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: TextField(key: ValueKey('editor'))),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(transientOpen, isFalse);
    expect(rootEscapeCount, 0);

    navigatorKey.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('detail'))),
    );
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('detail'), findsNothing);
    expect(rootEscapeCount, 0);

    await tester.tap(find.byKey(const ValueKey('editor')));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(rootEscapeCount, 0);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(rootEscapeCount, 1);
  });

  test('native host and template keep reusable Windows shell contracts', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    final templateNative = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/win32_window.cpp',
    ).readAsStringSync();
    final templateChrome = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/lib/src/shared/window_chrome.dart',
    ).readAsStringSync();
    final host = File('windows/runner/flutter_window.cpp').readAsStringSync();
    final contract = File(
      'windows/runner/windows_shell_contract.h',
    ).readAsStringSync();

    for (final token in [
      'kTitleBarLogicalHeight = 32',
      'kCaptionButtonLogicalWidth = 46',
      'kMinimumWindowLogicalWidth = 720',
      'kMinimumWindowLogicalHeight = 560',
      'kResizeBorderLogicalWidth = 8',
      'app/windows_caption_visuals',
      'DWMWA_WINDOW_CORNER_PREFERENCE',
      'kDwmWindowCornerPreferenceDoNotRound',
      'kDwmWindowCornerPreferenceRound',
      'UpdateRoundedCornerPreference',
    ]) {
      expect(contract, contains(token), reason: 'missing contract $token');
    }

    for (final shellSource in [native, templateNative]) {
      for (final token in [
        'kCustomFrameWindowStyle = WS_OVERLAPPEDWINDOW & ~WS_CAPTION',
        'HitTestResizeBorder',
        'HTMINBUTTON',
        'HTMAXBUTTON',
        'HTCLOSE',
        'HTCAPTION',
        'WM_NCCALCSIZE',
        'WM_NCPAINT',
        'WM_NCUAHDRAWCAPTION',
        'WM_NCUAHDRAWFRAME',
        'WM_GETMINMAXINFO',
        'WM_NCRBUTTONUP',
        'TrackPopupMenu',
        'DwmExtendFrameIntoClientArea',
        'windows_shell::UpdateRoundedCornerPreference',
      ]) {
        expect(
          shellSource,
          contains(token),
          reason: 'missing native contract $token',
        );
      }
    }

    for (final token in [
      'StackFit.expand',
      'MediaQuery(data: contentMediaQuery, child: widget.child)',
      'mediaQuery.padding.top + titleBarHeight',
      'mediaQuery.viewPadding.top + titleBarHeight',
      'color: Colors.transparent',
    ]) {
      expect(
        templateChrome,
        contains(token),
        reason: 'missing template overlay contract $token',
      );
    }

    expect(host, contains('windows_shell::kCaptionVisualChannel'));
    expect(host, contains('IsZoomed(GetHandle())'));
  });

  test('Windows host owns multi-view and Acrylic release contracts', () {
    final mainHost = File('windows/runner/main.cpp').readAsStringSync();
    final host = File('windows/runner/flutter_window.cpp').readAsStringSync();
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    final backdrop = File(
      'windows/runner/windows_backdrop_controller.cpp',
    ).readAsStringSync();
    final generatedPlugins = File(
      'windows/flutter/generated_plugins.cmake',
    ).readAsStringSync();
    final runnerCmake = File(
      'windows/runner/CMakeLists.txt',
    ).readAsStringSync();
    final secondaryChrome = File(
      'windows/runner/secondary_window_chrome.cpp',
    ).readAsStringSync();

    for (final token in [
      'MultiViewDesktopInitializeShellIntegration',
      'MultiViewDesktopTryForwardTaskbarMenuActivation',
      'SetQuitOnClose(false)',
    ]) {
      expect(mainHost, contains(token), reason: 'missing main host contract $token');
    }

    for (final token in [
      'MultiViewDesktopPrepareEngine',
      'MultiViewDesktopCreateMainView',
      'MultiViewDesktopGetMainViewId',
      'MultiViewDesktopGetFlutterHwnd',
      'MultiViewDesktopGetEngineRef',
      'MultiViewDesktopHandleWindowProc',
      'FlutterDesktopEngineGetMessenger',
      'windows_shell::kBackdropChannel',
      'applyToView',
      'viewId',
    ]) {
      expect(host, contains(token), reason: 'missing multi-view host contract $token');
    }

    for (final token in [
      'secondary_window_chrome.cpp',
      'comctl32.lib',
    ]) {
      expect(
        runnerCmake,
        contains(token),
        reason: 'secondary native chrome is not linked: $token',
      );
    }

    for (final token in [
      'SetWindowSubclass',
      'HitTestWindowFrame',
      'WM_DPICHANGED',
      'WM_THEMECHANGED',
      'WM_DWMCOMPOSITIONCHANGED',
    ]) {
      expect(
        secondaryChrome,
        contains(token),
        reason: 'missing secondary chrome contract $token',
      );
    }

    for (final token in [
      'EnsureSecondaryWindowChrome',
      'viewStateChanged',
      'closable',
    ]) {
      expect(
        host,
        contains(token),
        reason: 'secondary chrome is not wired into host: $token',
      );
    }

    for (final token in [
      'DWMWA_SYSTEMBACKDROP_TYPE',
      'kDwmSystemBackdropTransientWindow',
      'DwmIsCompositionEnabled',
      'SPI_GETHIGHCONTRAST',
      'SM_REMOTESESSION',
    ]) {
      expect(backdrop, contains(token), reason: 'missing Acrylic contract $token');
    }

    for (final token in [
      'WM_THEMECHANGED',
      'WM_SETTINGCHANGE',
      'WM_DWMCOMPOSITIONCHANGED',
      'WM_DPICHANGED',
    ]) {
      expect(native, contains(token), reason: 'missing backdrop lifecycle $token');
    }

    // flutter pub get must regenerate the Windows plugin list before release.
    expect(
      generatedPlugins,
      contains('multiview_desktop'),
      reason: 'workspace resolution did not register multiview_desktop',
    );
  });

}

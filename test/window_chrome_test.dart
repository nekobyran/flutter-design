import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/shared/platform/app_windows_backdrop_platform.dart';

import 'package:flutter_design/src/shared/window_chrome.dart';

import 'package:flutter_design/src/shared/windows_app_shell.dart';
import 'package:flutter_design/src/theme/app_theme.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';

void main() {
  testWidgets(
    'Windows chrome owns the caption background and consumes its safe area',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: WindowChrome(
              title: 'Reusable App',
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

        expect(
          find.descendant(
            of: titleBarFinder,
            matching: find.text('Reusable App'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(of: titleBarFinder, matching: find.byType(Icon)),
          findsNothing,
        );
        expect(titleRect.top, 0);
        expect(titleRect.height, AppUiTokens.windowsTitleBarHeight);
        expect(contentRect.top, 0);
        expect(
          tester
              .getRect(
                find.byKey(const ValueKey('app-window-acrylic-background')),
              )
              .top,
          0,
        );
        // The root background covers y=0; component surfaces start below the
        // caption and inherit an already-consumed safe area.
        final contentContext = tester.element(
          find.byKey(const ValueKey('window-content')),
        );
        expect(
          MediaQuery.paddingOf(contentContext).top,
          AppUiTokens.windowsTitleBarHeight,
        );
        expect(
          MediaQuery.viewPaddingOf(contentContext).top,
          AppUiTokens.windowsTitleBarHeight,
        );
        expect(captionRect.width, AppUiTokens.windowsCaptionButtonsWidth);
        for (var id = 1; id <= 3; id++) {
          expect(
            find.byKey(ValueKey('windows-caption-button-$id')),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('windows-caption-glyph-$id')),
            findsOneWidget,
          );
          expect(
            tester.getSize(find.byKey(ValueKey('windows-caption-glyph-$id'))),
            const Size.square(10),
          );
        }
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('Acrylic title bar stays transparent', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        transparentWindow: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const WindowChrome(title: 'Acrylic', child: SizedBox.expand()),
        ),
      );
      await tester.pump();

      final titleBar = tester.widget<Container>(
        find.byKey(const ValueKey('windows-custom-titlebar')),
      );
      expect(titleBar.color, Colors.transparent);
      // The scaffold layer paints nothing in backdrop mode; the shell's
      // navigation surface and the DWM system material below it own the
      // background, so no opaque sheet can cover the acrylic.
      expect(theme.scaffoldBackgroundColor, Colors.transparent);
      expect(
        theme.appBarTheme.backgroundColor,
        theme.extension<AppSurfaceHierarchy>()!.navigationSurface,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('native backdrop activity keeps the app theme in sync', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('app/windows_backdrop');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isSupported') return true;
      if (call.method == 'setEnabled') return true;
      return null;
    });

    try {
      await tester.pumpWidget(const LumaShowcaseApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      ThemeData currentTheme() => Theme.of(
        tester.element(find.byKey(const ValueKey('windows-custom-titlebar'))),
      );

      expect(
        currentTheme().extension<AppMaterialSurfaceTokens>()!.micaSurface.a,
        closeTo(.42, .001),
      );

      final inactive = const StandardMethodCodec().encodeMethodCall(
        MethodCall('activeChanged', false),
      );
      await messenger.handlePlatformMessage(
        'app/windows_backdrop',
        inactive,
        (_) {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(
        currentTheme().extension<AppMaterialSurfaceTokens>()!.micaSurface.a,
        1,
      );

      final active = const StandardMethodCodec().encodeMethodCall(
        MethodCall('activeChanged', true),
      );
      await messenger.handlePlatformMessage(
        'app/windows_backdrop',
        active,
        (_) {},
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(
        currentTheme().extension<AppMaterialSurfaceTokens>()!.micaSurface.a,
        closeTo(.42, .001),
      );
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('non-Windows targets do not receive desktop window chrome', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: WindowChrome(title: 'Reusable App', child: Text('content')),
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
    final runtimeChrome = File(
      'lib/src/shared/window_chrome.dart',
    ).readAsStringSync();
    final assetChrome = File(
      'skill-package/flutter-app-design/assets/shared/window_chrome.dart',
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
        // Windows adds WS_CAPTION back to a requested style anyway, so masking
        // it out never produced a caption-less window -- it only made the
        // code's stated intent differ from the live style. The caption band
        // itself is collapsed by WM_NCCALCSIZE once DWM has had first refusal.
        'kCustomFrameWindowStyle = WS_OVERLAPPEDWINDOW;',
        'HitTestResizeBorder',
        'HTMINBUTTON',
        'HTMAXBUTTON',
        'HTCLOSE',
        'HTCAPTION',
        'WM_NCCALCSIZE',
        'WM_NCACTIVATE',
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
      "key: const ValueKey('app-window-content-viewport')",
      'data: contentMediaQuery',
      'color: Colors.transparent',
    ]) {
      expect(
        templateChrome,
        contains(token),
        reason: 'missing template overlay contract $token',
      );
    }

    // The title bar is a transparent overlay, not a reserved band: the strip
    // insets that painted a second tonal layer across the top must stay gone
    // from both the runtime chrome and the template the skill ships.
    for (final chromeSource in [runtimeChrome, templateChrome]) {
      for (final reservedInset in [
        'mediaQuery.padding.top + ',
        'mediaQuery.viewPadding.top + ',
      ]) {
        expect(
          chromeSource,
          isNot(contains(reservedInset)),
          reason: 'reserved title-bar inset $reservedInset came back',
        );
      }
    }

    for (final chromeSource in [runtimeChrome, templateChrome, assetChrome]) {
      expect(chromeSource, contains('_CaptionGlyphPainter'));
      expect(chromeSource, isNot(contains('titleIcon')));
      expect(chromeSource, isNot(contains('Icon(')));
      expect(chromeSource, isNot(contains('Text(')));
      expect(chromeSource, isNot(contains('AppSurfaceHierarchy')));
      expect(chromeSource, isNot(contains('Segoe Fluent Icons')));
      expect(chromeSource, isNot(contains('Segoe MDL2 Assets')));
    }

    for (final token in [
      'SetNextFrameCallback',
      'kShowWindowFallbackTimer',
      'SetTimer(GetHandle()',
      'flutter_controller_->ForceRedraw();',
      'Show();',
      'case WM_TIMER:',

      'KillTimer(hwnd, kShowWindowFallbackTimer)',
    ]) {
      expect(
        host,
        contains(token),
        reason: 'missing host startup token $token',
      );
    }
    // Both hosts suppress Windows' default non-client activation repaint so
    // DWM/DefWindowProc cannot flash the legacy resize frame before the Flutter
    // client surface presents.
    for (final shellSource in [native, templateNative]) {
      expect(shellSource, contains('case WM_NCACTIVATE:'));
      expect(shellSource, contains('return TRUE;'));
      expect(shellSource, contains('case WM_NCCALCSIZE:'));
    }
    final templateHost = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/flutter_window.cpp',
    ).readAsStringSync();
    expect(templateHost, contains('kShowWindowFallbackTimer'));
    expect(host, contains('windows_shell::kCaptionVisualChannel'));
    expect(host, contains('IsZoomed(GetHandle())'));
  });

  for (final scale in <double>[1.25, 1.5]) {
    testWidgets('Windows title bar stays unclipped at ${scale}x DPI', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      tester.view.devicePixelRatio = scale;
      tester.view.physicalSize = Size(1280 * scale, 720 * scale);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      try {
        await tester.pumpWidget(
          const MaterialApp(
            home: WindowChrome(
              title: 'Flutter Design 控件库 · 中文字体回退与裁剪验证',
              child: SizedBox.expand(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final titleBar = tester.getRect(
          find.byKey(const ValueKey('windows-custom-titlebar')),
        );
        final captions = tester.getRect(
          find.byKey(const ValueKey('windows-caption-visuals')),
        );
        expect(titleBar.height, AppUiTokens.windowsTitleBarHeight);
        expect(captions.width, AppUiTokens.windowsCaptionButtonsWidth);
        expect(tester.takeException(), isNull);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }

  test(
    'Windows backdrop adapter forwards native activeChanged state',
    () async {
      final adapter = MethodChannelAppWindowsBackdropPlatform();
      final active = adapter.activeChanges.first;
      final encoded = const StandardMethodCodec().encodeMethodCall(
        const MethodCall('activeChanged', true),
      );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage('app/windows_backdrop', encoded, (_) {});
      expect(await active, isTrue);
      await adapter.dispose();
    },
  );

  test('runtime Windows host implements the promised system backdrop', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();
    final host = File('windows/runner/flutter_window.cpp').readAsStringSync();
    final contract = File(
      'windows/runner/windows_shell_contract.h',
    ).readAsStringSync();
    final adapter = File(
      'lib/src/shared/platform/app_windows_backdrop_platform.dart',
    ).readAsStringSync();

    // Contract shared by the runtime host and the starter template it ships.
    for (final token in [
      'IsBackdropEnvironmentAvailable',
      'SM_REMOTESESSION',
      'SPI_GETHIGHCONTRAST',
      'DwmIsCompositionEnabled',
      'kAccentEnableAcrylicBlurBehind',
      'SetWindowCompositionAttribute',
      'WCA_ACCENT_POLICY',
      'SetClientAreaAcrylic',
      'ReapplySystemBackdrop',
      'WM_DWMCOMPOSITIONCHANGED',
      'kTitleBarLogicalHeight',
    ]) {
      expect(native, contains(token), reason: 'missing backdrop token $token');
    }

    // The runtime host carries the material with the composition accent brush:
    // `DWMWA_SYSTEMBACKDROP_TYPE` only reaches the non-client band the window has
    // already collapsed, so the tint lives in the accent gradient instead. The
    // two alpha constants are load-bearing -- a near-zero gradient reads as a
    // flat panel and an opaque one veils the blur entirely.
    for (final token in [
      'kAcrylicTintDark',
      'kAcrylicTintLight',
      'SetSystemBackdropEnabled',
      'system_backdrop_active_',
    ]) {
      expect(native, contains(token), reason: 'missing accent token $token');
    }

    // The initialized template uses the same native host contract as runtime.
    // Native shell delivery is manifest-managed, so the two files must not drift.
    final templateNative = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/win32_window.cpp',
    ).readAsStringSync();
    expect(templateNative, native);
    for (final token in [
      'kAccentEnableAcrylicBlurBehind',
      'SetWindowCompositionAttribute',
      'SetClientAreaAcrylic',
      'kAcrylicTintDark',
      'kAcrylicTintLight',
    ]) {
      expect(
        templateNative,
        contains(token),
        reason: 'missing template accent token $token',
      );
    }

    expect(contract, contains('app/windows_backdrop'));
    expect(host, contains('windows_shell::kBackdropChannel'));
    expect(host, contains('SetSystemBackdropEnabled'));
    expect(adapter, contains("MethodChannel('app/windows_backdrop')"));
  });

  test('hot window messages do not renegotiate DWM backdrop state', () {
    final native = File('windows/runner/win32_window.cpp').readAsStringSync();

    String between(String start, String end) {
      final startIndex = native.indexOf(start);
      final endIndex = native.indexOf(end, startIndex + start.length);
      expect(startIndex, greaterThanOrEqualTo(0), reason: 'missing $start');
      expect(endIndex, greaterThan(startIndex), reason: 'missing $end');
      return native.substring(startIndex, endIndex);
    }

    final dpiBlock = between('case WM_DPICHANGED:', 'case WM_SIZE:');
    expect(dpiBlock, isNot(contains('UpdateFrameExtension();')));
    expect(dpiBlock, isNot(contains('ReapplySystemBackdrop();')));

    final sizeBlock = between('case WM_SIZE:', 'case WM_ACTIVATE:');
    expect(sizeBlock, isNot(contains('ReapplySystemBackdrop();')));
    expect(sizeBlock, contains('window_maximized_state_configured_'));

    final activateBlock = between('case WM_ACTIVATE:', 'case WM_THEMECHANGED:');
    expect(activateBlock, isNot(contains('ReapplySystemBackdrop();')));
    expect(activateBlock, contains('LOWORD(wparam) != WA_INACTIVE'));

    final themeBlock = between(
      'case WM_THEMECHANGED:',
      'case WM_SETTINGCHANGE:',
    );
    expect(themeBlock, contains('UpdateTheme(hwnd, material_dark_mode_);'));
    expect(themeBlock, isNot(contains('ReapplySystemBackdrop();')));

    final colorizationBlock = between(
      'case WM_DWMCOLORIZATIONCOLORCHANGED:',
      'case WM_DWMCOMPOSITIONCHANGED:',
    );

    expect(
      colorizationBlock,
      contains('UpdateTheme(hwnd, material_dark_mode_);'),
    );
    expect(colorizationBlock, isNot(contains('ReapplySystemBackdrop();')));

    final compositionBlock = between(
      'case WM_DWMCOMPOSITIONCHANGED:',
      'return DefWindowProc',
    );
    expect(compositionBlock, contains('system_backdrop_configured_ = false;'));
    expect(compositionBlock, contains('frame_extension_configured_ = false;'));
    expect(compositionBlock, contains('ReapplySystemBackdrop();'));

    expect(native, contains('frame_extension_configured_'));
    expect(native, isNot(contains('frame_extension_dpi_')));
    // The frame extension exists only to keep the DWM window shadow. One single
    // extended pixel is what `flutter_acrylic` and `bitsdojo_window` both use;
    // a full-window or title-bar-high strip made DWM own client-area paint and
    // is what stopped the material from reaching the app background.
    expect(native, contains('MARGINS{0, 0, 1, 0}'));
    expect(native, isNot(contains('frame_extension_full_window_')));
    expect(native, contains('window_class.style = 0;'));
    expect(native, isNot(contains('CS_HREDRAW | CS_VREDRAW')));
    expect(native, contains('SWP_NOZORDER | SWP_NOACTIVATE'));
    expect(native, contains('case WM_NCACTIVATE:'));
    expect(native, contains('return TRUE;'));

    expect(
      native,
      isNot(
        contains(
          'if (!system_backdrop_active_) {\n        UpdateFrameExtension();',
        ),
      ),
    );
  });
}

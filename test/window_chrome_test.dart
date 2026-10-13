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

  testWidgets('Windows chrome initializes the native plugin once', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel(WindowsChromeContract.chromeChannel);
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });

    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: WindowChrome(title: 'Plugin host', child: SizedBox.expand()),
        ),
      );
      await tester.pump();
      expect(calls, ['initialize']);
    } finally {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    }
  });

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
      await tester.pumpWidget(const FlutterDesignShowcaseApp());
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
    final pluginHost = File(
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();
    final pluginEntry = File(
      'plugin/flutter_design_windows/windows/'
      'flutter_design_windows_plugin.cpp',
    ).readAsStringSync();
    final stockRunner = File(
      'windows/runner/win32_window.cpp',
    ).readAsStringSync();
    final templateRunner = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/win32_window.cpp',
    ).readAsStringSync();
    // The template and the asset mirror ship the plugin host itself; the runner
    // files beside it stay the stock Flutter host.
    final templatePluginHost = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();
    final assetPluginHost = File(
      'skill-package/flutter-app-design/assets/plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();
    final templateHost = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/flutter_window.cpp',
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
    final stockHost = File(
      'windows/runner/flutter_window.cpp',
    ).readAsStringSync();
    final contract = File(
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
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

    // The plugin host is the single native shell owner; the template mirror has
    // to carry that same file rather than a runner-side copy of the contract.
    for (final shellSource in [pluginHost, templatePluginHost]) {
      for (final token in [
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
    expect(templatePluginHost, pluginHost);
    expect(assetPluginHost, pluginHost);
    for (final runnerSource in [stockRunner, templateRunner]) {
      expect(runnerSource, contains('WS_OVERLAPPEDWINDOW'));
      expect(
        runnerSource,
        contains('window_class.style = CS_HREDRAW | CS_VREDRAW;'),
      );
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
      'flutter_controller_->ForceRedraw();',
      'Show();',
      'RegisterPlugins(flutter_controller_->engine());',
    ]) {
      expect(
        stockHost,
        contains(token),
        reason: 'missing stock host startup token $token',
      );
    }
    expect(pluginHost, contains('case WM_NCACTIVATE:'));
    expect(pluginHost, contains('case WM_NCCALCSIZE:'));
    expect(pluginHost, contains('case WM_NCPAINT:'));
    for (final token in [
      'RegisterTopLevelWindowProcDelegate',
      'GetAncestor(view_window, GA_ROOT)',
      'DynamicIslandMessageBridge',
      'OpenWithBridge',
    ]) {
      expect(
        pluginEntry,
        contains(token),
        reason: 'missing plugin token $token',
      );
    }
    // The template runner stays the stock Flutter host and starts up exactly
    // like the showcase runner.
    for (final token in [
      'SetNextFrameCallback',
      'flutter_controller_->ForceRedraw();',
      'Show();',
      'RegisterPlugins(flutter_controller_->engine());',
    ]) {
      expect(
        templateHost,
        contains(token),
        reason: 'missing template stock host startup token $token',
      );
    }
    expect(pluginHost, contains('windows_shell::kCaptionVisualChannel'));
    expect(pluginHost, contains('IsZoomed(top_level_)'));
    // Neither runner carries the plugin's native owners: the plugin is their
    // only source.
    for (final runnerHost in [stockHost, templateHost]) {
      expect(runnerHost, isNot(contains('SetSystemBackdropEnabled')));
      expect(runnerHost, isNot(contains('DynamicIslandMessageBridge')));
      expect(runnerHost, isNot(contains('OpenWithBridge')));
    }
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
    final native = File(
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();
    final host = File(
      'plugin/flutter_design_windows/windows/'
      'flutter_design_windows_plugin.cpp',
    ).readAsStringSync();
    final contract = File(
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
    ).readAsStringSync();
    final stockHost = File(
      'windows/runner/flutter_window.cpp',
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
      'kWindowCompositionAttributeAccentPolicy',
      'SetClientAreaAcrylic',
      'ReapplyBackdrop',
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
      'SetBackdropEnabled',
      'backdrop_active_',
    ]) {
      expect(native, contains(token), reason: 'missing accent token $token');
    }

    // The showcase runner stays stock; the plugin is the only owner of the
    // native Windows shell and backdrop channels.
    expect(stockHost, isNot(contains('SetSystemBackdropEnabled')));
    expect(stockHost, isNot(contains('app/windows_backdrop')));
    expect(stockHost, isNot(contains('windows_shell_contract.h')));
    for (final token in [
      'kAccentEnableAcrylicBlurBehind',
      'SetWindowCompositionAttribute',
      'SetClientAreaAcrylic',
      'kAcrylicTintDark',
      'kAcrylicTintLight',
    ]) {
      expect(
        native,
        contains(token),
        reason: 'missing plugin accent token $token',
      );
    }

    expect(contract, contains('app/windows_backdrop'));
    expect(native, contains('windows_shell::kBackdropChannel'));
    expect(native, contains('SetBackdropEnabled'));
    expect(host, contains('RegisterTopLevelWindowProcDelegate'));
    expect(adapter, contains("MethodChannel('app/windows_backdrop')"));
  });

  test('hot window messages do not renegotiate DWM backdrop state', () {
    final native = File(
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();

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
    expect(sizeBlock, contains('maximized_configured_'));

    final activateBlock = between('case WM_ACTIVATE:', 'case WM_THEMECHANGED:');
    expect(activateBlock, isNot(contains('ReapplySystemBackdrop();')));
    expect(activateBlock, contains('LOWORD(wparam) != WA_INACTIVE'));

    final themeBlock = between(
      'case WM_THEMECHANGED:',
      'case WM_SETTINGCHANGE:',
    );
    expect(themeBlock, contains('UpdateTheme(material_dark_);'));
    expect(themeBlock, isNot(contains('ReapplyBackdrop();')));

    final colorizationBlock = between(
      'case WM_DWMCOLORIZATIONCOLORCHANGED:',
      'case WM_DWMCOMPOSITIONCHANGED:',
    );

    expect(colorizationBlock, contains('UpdateTheme(material_dark_);'));
    expect(colorizationBlock, isNot(contains('ReapplyBackdrop();')));

    final compositionBlock = between(
      'case WM_DWMCOMPOSITIONCHANGED:',
      'return DefSubclassProc',
    );
    expect(compositionBlock, contains('backdrop_configured_ = false;'));
    expect(compositionBlock, contains('frame_extension_configured_ = false;'));
    expect(compositionBlock, contains('ReapplyBackdrop();'));

    expect(native, contains('frame_extension_configured_'));
    expect(native, isNot(contains('frame_extension_dpi_')));
    // The frame extension exists only to keep the DWM window shadow. One single
    // extended pixel is what `flutter_acrylic` and `bitsdojo_window` both use;
    // a full-window or title-bar-high strip made DWM own client-area paint and
    // is what stopped the material from reaching the app background.
    expect(native, contains('MARGINS{0, 0, 1, 0}'));
    expect(native, isNot(contains('frame_extension_full_window_')));
    expect(native, contains('SWP_NOZORDER | SWP_NOACTIVATE'));
    expect(native, contains('case WM_NCACTIVATE:'));
    expect(native, contains('case WM_NCPAINT:'));

    expect(
      native,
      isNot(contains('if (!backdrop_active_) {\n        ReapplyBackdrop();')),
    );
  });
}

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

  test('the nested plugin host collapses the Windows caption frame', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('flutter_design_windows:'));
    expect(pubspec, contains('path: plugin/flutter_design_windows'));

    final pluginPubspec = File(
      'plugin/flutter_design_windows/pubspec.yaml',
    ).readAsStringSync();
    expect(
      pluginPubspec,
      contains('pluginClass: FlutterDesignWindowsPluginCApi'),
    );

    final pluginCmake = File(
      'plugin/flutter_design_windows/windows/CMakeLists.txt',
    ).readAsStringSync();
    expect(pluginCmake, contains('flutter_design_windows'));

    final pluginHost = File(
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    ).readAsStringSync();

    // Windows adds WS_CAPTION back to a requested style, so the plugin host
    // subclasses the top-level window, gives DWM first refusal on every
    // non-client message and then collapses the caption band instead of
    // masking it with a second frame.
    for (final token in <String>[
      'SetWindowSubclass(',
      'DwmDefWindowProc(hwnd, message, wparam, lparam, &dwm_result)',
      'case WM_NCCALCSIZE:',
      'case WM_NCACTIVATE:',
      'case WM_NCPAINT:',
      'case WM_NCUAHDRAWCAPTION:',
      'case WM_NCUAHDRAWFRAME:',
      'windows_shell::kTitleBarLogicalHeight',
      'SetWindowCompositionAttribute',
    ]) {
      expect(
        pluginHost,
        contains(token),
        reason: 'missing plugin host caption token $token',
      );
    }

    final shellContract = File(
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
    ).readAsStringSync();
    expect(shellContract, contains('namespace windows_shell {'));
    expect(
      shellContract,
      contains('inline constexpr int kTitleBarLogicalHeight ='),
    );
    expect(shellContract, contains('kBackdropChannel'));
    expect(pluginHost, contains('kAccentEnableAcrylicBlurBehind'));

    final openWith = File(
      'plugin/flutter_design_windows/windows/open_with_bridge.cpp',
    ).readAsStringSync();
    expect(openWith, contains('Utf8FromUtf16'));

    final pluginEntry = File(
      'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp',
    ).readAsStringSync();
    expect(pluginEntry, contains('RegisterTopLevelWindowProcDelegate'));
    expect(pluginEntry, contains('DynamicIslandMessageBridge'));
    expect(pluginEntry, contains('OpenWithBridge'));

    final dynamicIsland = File(
      'plugin/flutter_design_windows/windows/dynamic_island_message_bridge.cpp',
    ).readAsStringSync();
    expect(dynamicIsland, contains('DynamicIslandMessageBridge'));

    // When executed inside the source repository, verify byte equality
    // against the canonical plugin assets mirror.
    const assetMirrorPrefix = '../../assets/plugin/flutter_design_windows';
    if (Directory(assetMirrorPrefix).existsSync()) {
      for (final relative in <String>[
        'pubspec.yaml',
        'windows/CMakeLists.txt',
        'windows/dynamic_island_message_bridge.cpp',
        'windows/dynamic_island_message_bridge.h',
        'windows/flutter_design_windows_plugin.cpp',
        'windows/flutter_design_windows_plugin.h',
        'windows/flutter_design_windows_plugin_c_api.cpp',
        'windows/include/flutter_design_windows/flutter_design_windows_plugin_c_api.h',
        'windows/open_with_bridge.cpp',
        'windows/open_with_bridge.h',
        'windows/window_chrome_host.cpp',
        'windows/window_chrome_host.h',
        'windows/windows_shell_contract.h',
      ]) {
        final templateCopy = File('plugin/flutter_design_windows/$relative');
        final assetCopy = File('$assetMirrorPrefix/$relative');
        expect(
          templateCopy.readAsBytesSync(),
          assetCopy.readAsBytesSync(),
          reason: 'template plugin drift for $relative',
        );
      }
    }
  });

  test('the initialized runner stays the stock Flutter host', () {
    for (final file in <String>[
      'windows/runner/CMakeLists.txt',
      'windows/runner/flutter_window.cpp',
      'windows/runner/flutter_window.h',
      'windows/runner/win32_window.cpp',
      'windows/runner/win32_window.h',
    ]) {
      expect(
        File(file).existsSync(),
        isTrue,
        reason: 'stock runner file must exist: $file',
      );
    }

    final stockHost = File(
      'windows/runner/win32_window.cpp',
    ).readAsStringSync();

    // The runner keeps the standard resizable frame; only the plugin host
    // touches the non-client band.
    expect(stockHost, contains('WS_OVERLAPPEDWINDOW'));
    expect(
      stockHost,
      contains('window_class.style = CS_HREDRAW | CS_VREDRAW;'),
    );
    for (final token in <String>[
      'kCustomFrameWindowStyle',
      'windows_shell_contract.h',
      'WM_NCUAHDRAWCAPTION',
      'WM_NCUAHDRAWFRAME',
      'SetWindowSubclass',
      'DynamicIslandMessageBridge',
      'OpenWithBridge',
    ]) {
      expect(
        stockHost,
        isNot(contains(token)),
        reason: 'the runner must not carry the plugin owner $token',
      );
    }

    final flutterWindow = File(
      'windows/runner/flutter_window.cpp',
    ).readAsStringSync();
    expect(
      flutterWindow,
      contains('RegisterPlugins(flutter_controller_->engine());'),
    );
    for (final token in <String>[
      'DynamicIslandMessageBridge',
      'OpenWithBridge',
      'SetSystemBackdropEnabled',
      'windows_shell_contract.h',
    ]) {
      expect(
        flutterWindow,
        isNot(contains(token)),
        reason: 'the runner must not carry the plugin token $token',
      );
    }

    final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
    for (final token in <String>[
      'dynamic_island_message_bridge',
      'open_with_bridge',
      'windows_shell_contract',
    ]) {
      expect(
        cmake,
        isNot(contains(token)),
        reason: 'the runner CMakeLists.txt must not reference $token',
      );
    }

    final flutterWindowH = File(
      'windows/runner/flutter_window.h',
    ).readAsStringSync();
    final win32WindowH = File(
      'windows/runner/win32_window.h',
    ).readAsStringSync();
    for (final token in <String>[
      'dynamic_island_message_bridge.h',
      'open_with_bridge.h',
      'windows_shell_contract.h',
    ]) {
      expect(flutterWindowH, isNot(contains(token)));
      expect(win32WindowH, isNot(contains(token)));
    }

    // The native bridges and the shell contract live in the plugin only, so no
    // runner-side copy may come back.
    for (final relative in <String>[
      'windows/runner/dynamic_island_message_bridge.cpp',
      'windows/runner/dynamic_island_message_bridge.h',
      'windows/runner/open_with_bridge.cpp',
      'windows/runner/open_with_bridge.h',
      'windows/runner/windows_shell_contract.h',
    ]) {
      expect(
        File(relative).existsSync(),
        isFalse,
        reason: 'legacy runner bridge $relative must stay removed',
      );
    }
  });
}

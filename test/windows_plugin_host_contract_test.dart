import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows plugin owns its native bridges without runner sources', () {
    String read(String path) =>
        File(path).readAsStringSync().replaceAll('\r\n', '\n');

    final pluginHeader = read(
      'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.h',
    );
    final pluginSource = read(
      'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp',
    );
    final chromeHost = read(
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
    );
    final shellContract = read(
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
    );
    final openWith = read(
      'plugin/flutter_design_windows/windows/open_with_bridge.cpp',
    );
    final cmake = read('plugin/flutter_design_windows/windows/CMakeLists.txt');
    final pubspec = read('plugin/flutter_design_windows/pubspec.yaml');

    expect(pubspec, contains('pluginClass: FlutterDesignWindowsPluginCApi'));
    expect(cmake, contains('PRIVATE NOMINMAX'));
    expect(cmake, contains('comctl32.lib'));
    expect(openWith, isNot(contains('#include "utils.h"')));
    expect(openWith, contains('Utf8FromUtf16'));

    expect(pluginHeader, contains('std::unique_ptr<OpenWithBridge>'));
    expect(
      pluginHeader,
      contains('std::unique_ptr<DynamicIslandMessageBridge>'),
    );
    expect(pluginSource, contains('RegisterTopLevelWindowProcDelegate'));
    expect(pluginSource, contains('DynamicIslandMessageBridge'));
    expect(pluginSource, contains('GetAncestor(view_window, GA_ROOT)'));
    expect(pluginSource, contains('"initialize"'));

    expect(chromeHost, contains('SetWindowSubclass'));
    expect(chromeHost, contains('ResolveTopLevel()'));
    expect(
      chromeHost,
      contains('DefSubclassProc(hwnd, message, wparam, lparam)'),
    );
    expect(chromeHost, contains('SetWindowCompositionAttribute'));
    expect(shellContract, contains('DWMWA_WINDOW_CORNER_PREFERENCE'));
  });

  test('package delivery keeps the Windows plugin and unified updater', () {
    final pubignore = File('.pubignore').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final updater = File('command/Update-FlutterDesign.ps1').readAsStringSync();
    final updateCore = File(
      'bin/src/flutter_design_updater.dart',
    ).readAsStringSync();
    final updateCli = File('bin/flutter_design_update.dart').readAsStringSync();
    final stockRunner = File(
      'windows/runner/flutter_window.cpp',
    ).readAsStringSync();

    expect(pubignore, isNot(contains('/lib/src/shared/window_chrome.dart')));
    expect(
      pubignore,
      isNot(
        contains('/lib/src/shared/platform/app_windows_backdrop_platform.dart'),
      ),
    );
    expect(
      pubignore,
      isNot(contains('/lib/src/shared/windows_app_shell.dart')),
    );
    expect(
      pubignore,
      isNot(contains('/lib/src/shared/app_escape_dispatcher.dart')),
    );
    expect(pubspec, contains('flutter_design_windows:'));
    expect(pubspec, contains('path: plugin/flutter_design_windows'));
    expect(updater, contains('bin/flutter_design_update.dart'));
    expect(updater, isNot(contains(r'flutter_design_windows@{path:')));
    expect(updateCli, contains('FlutterDesignUpdater'));
    expect(updateCore, contains("'flutter_design@{path:"));
    expect(updateCore, contains('package_config.json'));
    expect(updateCore, contains('update_standard_template.ps1'));
    expect(updateCore, contains("'pub', 'get'"));
    expect(updateCore, contains("'fork'"));
    expect(
      stockRunner,
      contains('RegisterPlugins(flutter_controller_->engine());'),
    );
    expect(stockRunner, isNot(contains('DynamicIslandMessageBridge')));
    expect(stockRunner, isNot(contains('OpenWithBridge')));
    expect(stockRunner, isNot(contains('SetSystemBackdropEnabled')));
  });
}

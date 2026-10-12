import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('file and open-with choosers remain application-owned', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final flutterPicker = File(
      'lib/src/shared/widgets/app_file_picker.dart',
    ).readAsStringSync();
    final flutterBrowser = File(
      'lib/src/shared/platform/app_file_picker_platform.dart',
    ).readAsStringSync();
    final flutterOpenWith = File(
      'lib/src/shared/widgets/app_open_with.dart',
    ).readAsStringSync();
    final windowsOpenWith = File(
      'plugin/flutter_design_windows/windows/open_with_bridge.cpp',
    ).readAsStringSync();
    final androidActivity = File(
      'android/app/src/main/kotlin/cc/nekobyran/flutter_design/MainActivity.kt',
    ).readAsStringSync();
    final kotlinPicker = File(
      'artifacts/kotlin-app-design/assets/widgets/AppFilePicker.kt',
    ).readAsStringSync();
    final rules = File(
      'skill-package/flutter-app-design/references/controls-navigation.md',
    ).readAsStringSync();

    expect(pubspec, isNot(contains('file_selector:')));
    expect(flutterPicker, isNot(contains('openFile(')));
    expect(flutterBrowser, contains('dart:io'));
    expect(androidActivity, isNot(contains('Intent.createChooser')));
    expect(androidActivity, isNot(contains('ACTION_OPEN_DOCUMENT')));
    expect(androidActivity, contains('codeCacheDir'));
    expect(androidActivity, contains('File(cacheDir, "open_with")'));
    expect(androidActivity, contains('copyTo'));
    expect(flutterOpenWith, contains('AppResponsiveGrid'));
    expect(flutterOpenWith, contains('AppOpenWithIconView'));
    expect(windowsOpenWith, contains('GetIconLocation'));
    expect(windowsOpenWith, contains('SHDefExtractIconW'));
    expect(windowsOpenWith, contains('SHLoadIndirectString'));

    expect(
      kotlinPicker,
      isNot(contains('ActivityResultContracts.OpenDocument')),
    );
    expect(kotlinPicker, isNot(contains('rememberLauncherForActivityResult')));
    expect(rules, contains('不得静默回退系统 picker'));
    expect(rules, contains('禁止用系统 chooser 冒充应用自绘列表'));
  });
}

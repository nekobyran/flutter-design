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

    expect(
      kotlinPicker,
      isNot(contains('ActivityResultContracts.OpenDocument')),
    );
    expect(kotlinPicker, isNot(contains('rememberLauncherForActivityResult')));
    expect(rules, contains('不得调用 `file_selector`'));
    expect(rules, contains('禁止调用 Android `Intent.createChooser`'));
  });
}

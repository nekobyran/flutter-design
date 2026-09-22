import 'dart:io';

import 'package:flutter_design/src/shared/windows_backdrop_preference_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('backdrop preference persists only the typed requested value', () async {
    final directory = await Directory.systemTemp.createTemp(
      'flutter-design-backdrop-',
    );
    addTearDown(() => directory.delete(recursive: true));

    final store = FileWindowsBackdropPreferenceStore(
      baseDirectory: directory.path,
    );

    expect(await store.readEnabled(), isNull);

    await store.writeEnabled(true);
    expect(await store.readEnabled(), isTrue);

    await store.writeEnabled(false);
    expect(await store.readEnabled(), isFalse);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android Release signing is fixed and never falls back to debug', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final gitignore = File('.gitignore').readAsStringSync();

    expect(gradle, contains('file("signing")'));
    expect(gradle, contains('release.keystore'));
    expect(gradle, contains('release.properties'));
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(
      gradle,
      contains('Release builds must never fall back to the debug key'),
    );
    expect(gradle, contains('expectedReleaseCertificateSha256'));
    expect(gradle, contains('releaseCertificateSha256()'));
    expect(gradle, contains('Android Release signing certificate changed.'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));

    expect(gitignore, contains('/android/app/signing/release.keystore'));
    expect(gitignore, contains('/android/app/signing/release.properties'));
  });
}

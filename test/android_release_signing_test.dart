import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android Release signing is fixed and never falls back to debug', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final gitignore = File('.gitignore').readAsStringSync();

    expect(gradle, contains('file("signing")'));
    expect(gradle, contains('release.keystore'));
    expect(gradle, contains('release.properties'));
    expect(gradle, contains('release.cer'));
    expect(gradle, contains('CertificateFactory.getInstance("X.509")'));
    expect(
      gradle,
      contains(
        'actualReleaseCertificate.encoded.contentEquals(expectedReleaseCertificate.encoded)',
      ),
    );
    expect(gradle, contains('signingConfigs.getByName("release")'));
    expect(
      gradle,
      contains('Release builds must never fall back to the debug key'),
    );
    expect(gradle, contains('Android Release signing certificate changed.'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    expect(gradle, isNot(contains('MessageDigest')));
    expect(gradle, isNot(contains('SHA-256')));

    expect(File('android/app/signing/release.cer').existsSync(), isTrue);
    expect(gitignore, contains('/android/app/signing/release.keystore'));
    expect(gitignore, contains('/android/app/signing/release.properties'));
    expect(gitignore, isNot(contains('/android/app/signing/release.cer')));
  });
}

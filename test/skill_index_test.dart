import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('animation review reference is pinned, licensed, and linked once', () {
    final review = File(
      'skill-package/flutter-app-design/references/motion-review.md',
    ).readAsStringSync();
    final external = File(
      'skill-package/flutter-app-design/references/external/'
      'emilkowalski-animation-reference/SKILL.md',
    ).readAsStringSync();

    const reference = 'external/emilkowalski-animation-reference/SKILL.md';
    expect(reference.allMatches(review).length, 1);
    expect(external, contains('https://github.com/emilkowalski/skills'));
    expect(external, contains('85e8e2363b713506e1d5b6e07a0eb2da66be1bc3'));
    expect(external, contains('License: MIT'));
    for (final name in <String>[
      'emil-design-eng',
      'animate',
      'animate-expo',
      'review-animations',
      'improve-animations',
      'find-animation-opportunities',
      'animation-vocabulary',
    ]) {
      expect(external, contains(name), reason: 'missing provenance area $name');
    }
    expect(external, contains('does not copy upstream implementation code'));
  });
}

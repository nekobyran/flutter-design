import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('animation skill reference is pinned, licensed, and linked once', () {
    final root = File(
      'skill-package/flutter-app-design/SKILL.md',
    ).readAsStringSync();
    final review = File(
      'skill-package/flutter-app-design/references/motion-review.md',
    ).readAsStringSync();
    final external = File(
      'skill-package/flutter-app-design/references/external/'
      'emilkowalski-animation-reference/SKILL.md',
    ).readAsStringSync();

    expect(root, contains('references/motion-review.md'));
    const reference = 'external/emilkowalski-animation-reference/SKILL.md';
    expect(reference.allMatches(review).length, 1);
    expect(external, contains('https://github.com/emilkowalski/skills'));
    expect(external, contains('85e8e2363b713506e1d5b6e07a0eb2da66be1bc3'));
    expect(external, contains('License: MIT'));
    expect(external, contains('Imported: 2026-09-19'));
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

  test('package skill metadata stays one-click and template-synchronized', () {
    final canonicalIndex = File(
      'skill-package/flutter-app-design/component_index.json',
    ).readAsStringSync();
    final templateIndex = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/'
      'skill-package/flutter-app-design/component_index.json',
    ).readAsStringSync();
    final canonicalTroubleshooting = File(
      'skill-package/flutter-app-design/references/basic-troubleshooting.md',
    ).readAsStringSync();
    final templateTroubleshooting = File(
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/'
      'skill-package/flutter-app-design/references/basic-troubleshooting.md',
    ).readAsStringSync();

    expect(templateIndex, canonicalIndex);
    expect(templateTroubleshooting, canonicalTroubleshooting);

    for (final internalDetail in <String>[
      'appSidebarViewportFraction',
      'appSidebarMinWidth',
      'appSidebarMaxWidth',
      'sidebarWidth',
      'resolveAdaptiveColumnCount',
      'showDialog for owned modal flows',
    ]) {
      expect(
        canonicalIndex,
        isNot(contains(internalDetail)),
        reason: 'package skill metadata must not expose $internalDetail',
      );
    }
  });
}

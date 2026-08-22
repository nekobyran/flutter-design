# Initialized Blank Flutter Template

Reusable Flutter/Material 3 baseline for Windows and Android. It intentionally contains no business/showcase UI and no project secret.

## What is already provisioned

- Material 3 `ColorScheme` theme, opaque surfaces, shared page-transition baseline, and `debugShowCheckedModeBanner: false`.
- Shared layered Escape dispatcher and reusable Windows app shell.
- Windows custom title bar with native resize/caption hit testing, Snap/system-menu semantics, DPI-aware 720x560dp minimum size, 32dp title bar, 46dp caption buttons, DWM corner updates, and centered/clamped 1301x855dp default size.
- Android edge-to-edge startup, SafeArea content baseline, high-refresh display-mode request, and release-only fail-closed signing configuration.

## First project creation is still mandatory Initialization

This package contains `.flutter-app-design-template.json`, not `.flutter-app-design-init.json`. Copying the template only provides reusable structural work. For every new project, read `references/initialization.md` completely, verify the baseline, materialize a unique package/application/display identity, create or restore that project's permanent Android Release key, run Verification, and only then write the real `.flutter-app-design-init.json` receipt.

## Android Release signing

No keystore, password, `release.properties`, or certificate fingerprint is shipped here. Debug/profile builds work without those files. Release builds fail closed until both files exist:

- `android/app/signing/release.keystore`
- `android/app/signing/release.properties`

Copy `android/app/signing/release.properties.example` to the ignored real path and replace every placeholder locally. Use a project-unique persistent key and back it up securely. Never commit either real signing file.

## Validation baseline

From the project root, use the Flutter SDK on an approved non-C drive:

```text
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build windows --debug
flutter build apk --debug
```

A release build before signing materialization is expected to fail closed.


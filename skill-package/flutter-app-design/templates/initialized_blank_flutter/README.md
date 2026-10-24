# Initialized Blank Flutter Template

Reusable Flutter/Material 3 baseline for Windows, Android, and Web. It intentionally contains no business/showcase UI and no project secret.

## What is already provisioned

- Material 3 `ColorScheme` theme, opaque surfaces, shared page-transition baseline, and `debugShowCheckedModeBanner: false`.
- Ready-to-build `web/index.html` and `web/flutter_bootstrap.js` with the shared FastStart loader, a real Flutter first-frame handoff, and native browser pinch zoom. One-finger gestures remain available to Flutter. Both Web files are managed by the standard template updater.
- Material hierarchy parity with Android/Kotlin: an injected OS dynamic palette is adopted verbatim (no seed re-derivation, no re-alpha), and the desktop material is confined to the root background, the navigation bars, and the transparent title-bar overlay (`windows_backdrop_material.dart` plus `micaSurface .42` / `acrylicOverlay .58` / `navigationSurface .72`) while dialogs, menus, cards, buttons, inputs, and pushed pages stay opaque.
- Shared layered Escape dispatcher and reusable Windows app shell.
- Windows custom title bar keeps the standard `WS_OVERLAPPEDWINDOW` style for native window semantics while suppressing visible non-client caption/frame painting after DWM first refusal; native resize/caption hit testing and Snap/system-menu semantics stay intact, page/surface backgrounds paint from y=0, and the transparent Flutter title-bar overlay injects the matching MediaQuery safe-area inset so interactive content stays below the drag strip.
- Android edge-to-edge startup, SafeArea content baseline, high-refresh display-mode request, and release-only fail-closed signing configuration.
- Thin-Dart presentation boundary: normal pages/widgets stay UI-only, while Flutter/native side effects live in typed `lib/src/shared/platform/` adapters or shell adapters; the template includes a boundary regression test.
- Application-owned `AppFilePickerButton`: Flutter draws and owns the complete file-browser window while `IoAppFileBrowserPlatform` uses only `dart:io` to enumerate locations the app can actually access; there is no `file_selector`, SAF/OpenDocument, Windows Common Item Dialog, or system picker fallback.
- Application-owned `AppAnchoredDropdown` plus the reusable `AppFadeExpandTransition`, `AppCardMorphRevealTransition`, and `AppStaggeredFadeReveal` provide an in-place card morph: the trigger frame grows seamlessly at the same origin and width, the selected row keeps its trigger rect, and surrounding rows stagger in by distance while the same micro corners stay capped at 4dp.
- Application-owned `AppMoreWaysToOpenButton`: Flutter draws the complete handler window while `MethodChannelAppOpenWithPlatform` only asks the platform for real handlers and launches the exact handler selected in the app; Android queries `ACTION_VIEW` activities and Windows enumerates Shell `IAssocHandler` entries without invoking a system chooser.
- Backend-neutral Material composite controls `AppVideoPlayer`, `AppImageViewerEditor`, `AppTextEditor`, and `AppMusicPlayer` are provisioned as reusable standard widgets. They expose typed UI state/callbacks while the host owns media decoding, media I/O, bitmap export, and persistence.


## First project creation is still mandatory Initialization


This package contains `.flutter-app-design-template.json`, not `.flutter-app-design-init.json`. Copying the template only provides reusable structural work. For every new project, read `references/initialization.md` completely, verify the baseline, materialize a unique package/application/display identity, create or restore that project's permanent Android Release key, run Verification, and only then write the real `.flutter-app-design-init.json` receipt.

## Android Release signing

No keystore, password, `release.properties`, or project-specific signing certificate is shipped here. Interactive Android debug/profile runs may work without those files, but explicit Android Debug APK/AAB packaging is prohibited. Release builds fail closed until all three project files exist:

- `android/app/signing/release.keystore`
- `android/app/signing/release.properties`
- `android/app/signing/release.cer`

Copy `android/app/signing/release.properties.example` to the ignored real path and replace every placeholder locally. Use a project-unique persistent key and back it up securely. Export that key's public X.509 certificate to `release.cer` and commit the public certificate as the continuity anchor; the build compares certificate bytes directly. Never commit the real keystore or credential properties.

## Validation baseline

From the project root, use the Flutter SDK on an approved non-C drive:

```text
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build windows --debug
flutter build web --release
flutter run -d <android-device>
```

`flutter run` is for interactive Android development only. Do not run `flutter build apk --debug`, `flutter build appbundle --debug`, Gradle `assembleDebug`/`bundleDebug`, or equivalent Debug package-generation tasks. A release build before signing materialization is expected to fail closed; after Initialization materializes the project Release key, Android package verification uses Release only.



## Standard template auto-update

This template is marked as `initialized-blank-flutter@31`. Standard reusable files listed in `standard_template_manifest.json` can be refreshed by the FlutterDesign skill updater without touching project identity, signing files, receipts, business pages, build caches, or `.dart_tool`. Keep business code out of listed standard files or intentionally fork them before removing them from the local manifest.


## Standard adaptive conversation sidebar

`AppAdaptiveConversationSidebar` is part of the updateable standard template set. It owns chat/project variants, wide master-detail presentation, portrait detail navigation, automatic page back buttons, and top-safe-area placement.

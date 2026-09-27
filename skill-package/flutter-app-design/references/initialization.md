# Initialization

> Rule class: **initialization-only** unless a rule explicitly says **conditional/migration**.  
> Initialization schema: `1`. Skill marker: `flutter-app-design@init-1`. Template marker: `initialized-blank-flutter@7`.


## Mandatory first-project rule

For every newly created Flutter project, read this file completely and execute **every** applicable check before feature work. A preinitialized template only satisfies reusable structural work; it never permits skipping this pass. Mark template-provided items as verified, then materialize the project-unique identity and Android release signing state before issuing a valid project receipt.

Before any Initialization run, project creation/bootstrap, or initialization-owned migration, use the newest Flutter stable release available at execution time from an approved non-C SDK root. If the active SDK is older or on beta/dev/master, switch/update to latest stable before feature work; record `flutter --version` and `flutter channel` as Initialization evidence.


After a successful pass write `.flutter-app-design-init.json`. On later iterations the normal read path is root `SKILL.md` + this tiny receipt + only the relevant domain partition(s). Do **not** reread this file when the receipt is current and the task does not affect initialization-owned files.

Reload and rerun Initialization when any of these is true: receipt missing/invalid; `schemaVersion != 1`; `skillMarker` differs; a requested platform is absent from `platforms`; an initialization-owned file/check is missing or materially changed; project identity or signing state is invalid; or the user explicitly requests bootstrap/migration/reinitialization.

## Project receipt contract

A valid receipt is UTF-8 JSON at project root with this minimum shape:

```json
{
  "schemaVersion": 1,
  "skillMarker": "flutter-app-design@init-1",
  "state": "complete",
  "platforms": ["windows", "android"],
  "template": {"id": "initialized-blank-flutter", "version": 7},

  "completedChecks": [],
  "projectIdentityMaterialized": true,
  "androidReleaseSigningMaterialized": true,
  "verifiedAt": "RFC3339 timestamp"
}
```

`state` must equal `complete`; checks may contain only verified items. A template baseline marker is not a valid project receipt.

## Initialization checklist

### 1. Shared Flutter shell and architecture
- Establish the normal directories and ownership split: pages under `lib/pages/<page>/`, shared UI under `lib/shared/<capability>/`, platform/FFI/MethodChannel adapters under `lib/shared/platform/` (or the project's existing `lib/src/...` equivalent), and theme/motion tokens under `lib/theme/`. Dart pages/widgets own rendering, navigation, motion, accessibility, input wiring and view-only transient state; deterministic protocol/network/parse/authorization/business-validation/retry/storage/file/process/crypto/model-conversion/algorithm work belongs in Rust shared core, while genuine OS capability calls stay isolated in narrow platform adapters.
- Install Material 3 theme plumbing based on `ColorScheme`, an opaque route/surface baseline, and the shared independent-page transition implementation. Set `debugShowCheckedModeBanner: false`.
- Install the shared `AppEscapeDispatcher`; wire the app/window shell once. Ongoing Escape semantics are owned by `architecture-theme.md` and `desktop.md`.
- Establish a stable adaptive shell that can reuse one Widget Tree/state/destination model across portrait/landscape and desktop/mobile. Do not preload every optional showcase widget into a blank project.

### 2. Windows structural bootstrap
- Provision `AppWindowsShell`, `WindowChrome`, `AppUiTokens`, `windows/runner/windows_shell_contract.h`, and the matching native runner integration once. Dart/native title-bar geometry and caption channel tokens must match.
- Provision the client-area custom title bar with DPI-aware native minimum tracking size `720×560dp`, resize border `8dp`, title bar `32dp`, three `46dp` caption hit regions, native system menu/Snap/double-click maximize/drag/resize semantics, and DWM rounded-corner updates. The Win32 style must explicitly exclude `WS_CAPTION` and suppress native non-client caption/frame painting. Flutter `WindowChrome` must be an overlay rather than a layout row: the page root paints from `y=0`, the 32dp title layer is transparent, and the same 32dp is injected into `MediaQuery` top padding/viewPadding so backgrounds extend under the title bar while interactive content stays below the drag strip.
- Provision the default Windows window at `1301×855dp`, center it in the work area, and clamp each axis to the available work area on smaller displays.
- Link `dwmapi.lib`, keep the Flutter/native caption method channel aligned, and verify normal/maximized corner behavior plus DPI changes. Ongoing desktop interaction/material/font/acrylic rules then come from `desktop.md`.

### 3. Android structural bootstrap
- Establish edge-to-edge system UI once: the page/surface background may extend behind the status bar while interactive content remains SafeArea-bounded; bottom interactive content must stop above system navigation insets. Ongoing behavior is owned by `mobile.md`.
- Establish high-refresh selection/request logic that follows the active display/window and requests a supported 90/120Hz-class mode when available without hard-locking the app to 60Hz. Re-evaluate on relevant lifecycle/display changes; power/thermal/device capability may lower the result.
- Establish release build hardening (code/resource shrink, obfuscation/symbol split where the project release pipeline supports it) and a **release-only, fail-closed signing path**. Debug/profile work must remain possible before project release identity is materialized.

### 4. Project-unique identity and release signing
- **Never copy a private keystore, signing password, release.properties, existing certificate fingerprint, production credential, or other secret from the skill/template into a new project.** The reusable template contains none.
- Materialize the new project's application/package/binary/display identity before completion; remove template placeholder identifiers from user-visible/package metadata.
- For Android, create a new project-unique persistent Release keystore at the project's fixed signing path, or restore that same project's established key from its secure backup. Generate local credentials only into gitignored files. Export the matching public X.509 certificate to `android/app/signing/release.cer` and keep that public certificate in Git as the continuity anchor. Configure `buildTypes.release` only to the dedicated release signing config; never fall back to debug signing.
- Enforce direct byte-for-byte comparison between the active keystore certificate and the tracked public certificate. Once established, a missing/mismatched key or certificate must fail Release rather than silently generating a replacement.

### 5. Template materialization
- Preferred reusable baseline: `templates/initialized_blank_flutter/` or `templates/initialized_blank_flutter.zip`.
- Standard-template files listed in `standard_template_manifest.json` are auto-update owned. Projects created from this template should keep business code outside those files or intentionally fork them and remove them from the local auto-update manifest.
- The baseline must contain only non-secret initialized shell/theme/escape/window/platform scaffolding, maintained standard reusable controls, an empty page, and template metadata. Standard controls may include their required public Flutter plugins and native bridge source, but must stay business-agnostic and unused by the blank home page. It must not contain showcase/business pages, build caches, `.dart_tool`, Gradle caches, keystores, passwords, release properties, or a valid completed project receipt.

- The baseline includes `.flutter-app-design-template.json`; use its structural checklist as evidence, but still execute this entire Initialization file and create the real project receipt only after project-unique steps pass.

## First-run verification gate

Before writing a `state=complete` receipt, run and record all applicable checks:
- `dart format`/`flutter analyze`/`flutter test`.
- Thin-Dart boundary source check: ordinary pages/widgets contain no direct `MethodChannel`/`EventChannel`, `dart:ffi`, `dart:io`, protocol parsing, persistence, retry/authorization state machines, or other core/platform side effects; genuine OS calls are isolated behind typed `shared/platform` or shell adapters, and raw platform/core payloads do not reach page/widget code.
- Windows debug build and source checks for custom title bar, DPI minimum, `1301×855`, DWM corners, caption channel, Escape shell, Material 3 theme, route underlay/motion plumbing, and every baseline Windows standard-control bridge with its declared Shell/COM link dependencies.
- Android Verification must not invoke any Debug APK/AAB packaging task. Use source checks for edge-to-edge, high-refresh request, release signing separation, and every baseline Android standard-control bridge such as file open-with discovery; after the new project's unique Release key exists, build Android Release for package verification. If signing materialization or the Release build fails, Initialization fails and the receipt stays incomplete; never substitute Debug packaging.

- Secret scan proving no keystore/password/release properties are present in the reusable template; validate receipt/template JSON schema and UTF-8.
- If generated from the packaged template, compare the archive entry set and file bytes directly against `templates/initialized_blank_flutter/`; no checksum sidecar is required.

Only then write/update `.flutter-app-design-init.json` with non-empty `completedChecks` and the actual verification timestamp.

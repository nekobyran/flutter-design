# Liquid glass upstream and native verification

FlutterDesign uses `liquid_glass_widgets: 1.11.0` from
[sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)
under its MIT license. [Han1mePlus](https://github.com/1wc10086/Han1mePlus) uses
the same independent library via `GlassTabBar.bottom` (its declared version was
0.27.0). Our adapter delegates to upstream `GlassPage` and `GlassTabBar.bottom`;
no local lens renderer remains. Han1mePlus itself is AGPL-3.0; its application
code is not vendored.

## Public integration

Import `package:flutter_design/flutter_design.dart`. Use `AppLiquidGlassPage`
with the actual page as `body` and `AppLiquidGlassBottomBar` as
`bottomNavigationBar`. The wrapper mounts the background once and lets it
scroll below the floating navigation. Keep navigation state and callbacks in
the consumer. Do not recreate the shader or capture stack in a business page.

The upstream chooses shader backdrop or capture rendering for the platform.
`AppLiquidGlassPage` supplies one live page and enables background sampling.
Glass belongs to the navigation
surface; the wrapper does not apply glass to dialogs, buttons, or detail panes.
This is separate from the shared Windows Acrylic window background.

## Template propagation

The initialized template declares the upstream dependency. Template manifest
version 22 declares `pubspecDependencies.liquid_glass_widgets = 1.11.0`.
`tools/update_standard_template.ps1` updates that dependency in the existing
pubspec without replacing business dependencies, asset declarations, comments,
or project identity. Its dry run does not write files or create target folders.
Package consumers obtain the dependency through FlutterDesign's own pubspec.

## Historical verification on 2026-10-08 (previous liquid_glass_easy engine)

- Public component tests: navigation semantics, reduced motion, one background
  mount and scroll retention.
- Catalog tests: glass owns a full viewport and uses the standard page header;
  it is listed with page components.
- Source, asset, and initialized-template component files are byte-identical.
- Template dependency fixture: dry run preserves bytes; update preserves custom
  path dependencies and business assets; repeat update is unchanged.
- Windows Flutter 3.47.5 reports Impeller OpenGLESSDF. Native integration finds
  the compiled upstream `RenderLiquidGlassLens` and real
  `_ImpellerShaderBackdropLayer`; background changes update bottom-region pixels.
- Actual window capture with default blur shows diagonal stripes bending inside
  the capsule, edge highlights, color separation, and blur. The capture was
  limited to the test window on the available primary display. The test process
  was closed after capture and the UI lock released.

Native evidence directory:
`build/native-glass-runtime-20261008010428/evidence`.
Actual window image:
`build/native-glass-runtime-20261008010428/window-evidence/window-glass-default.png`.

`RenderRepaintBoundary.toImage()` output in this environment does not reproduce
this shader's on-screen backdrop effect. Those images and the pixel-change
assertion establish background response only; they do not establish optical
refraction. Use actual window captures for visual acceptance.

The actual showcase Windows debug build also succeeds. Process 29200 opens
the main window; the Pages catalog opens the full-screen glass component with
the standard shared title background and live content underneath the lens.
Screenshot: .tmp/showcase-glass-debug-control.png. The showcase was left
running after verification.

## Kotlin navigation counterpart

`artifacts/kotlin-app-design/assets/widgets/AppLiquidGlassBottomBar.kt` now
uses Apache-2.0 AndroidLiquidGlass / Backdrop 1.0.6 from
https://github.com/Kyant0/AndroidLiquidGlass/tree/1.0.6, through the Maven
coordinate `io.github.kyant0:backdrop:1.0.6`. The former gradient-only glass
surfaces are removed. `AppLiquidGlassPage` remembers one layer backdrop,
mounts the body once, and passes the backdrop to a bottom navigation slot.
The bar applies upstream vibrancy, blur and lens effects. Its selected pill
is an ordinary Material `primaryContainer` surface; other content does not
receive glass.

Upstream `Blur.kt` omits blur below Android API 31; `Lens.kt` omits refraction
below API 33. These platform differences remain explicit in the widget and
skill documentation. This is a shared integration and navigation contract,
not a claim that Flutter and Android produce identical optical output.

The existing `verification/kotlin-wave-liquid-fixture` independently compiles
both the widget and `LiquidGlassConsumer.kt`, which invokes the wrapper and
bar with controlled selection. `:app:compileDebugKotlin` passed. Full
`:app:assembleDebug` first exposed the fixture's stale API 36 / AGP 9.0.1
configuration: the existing Material 3 1.5.0-alpha29 dependency requires API
37 and AGP 9.1+. Forward updating this fixture to API 37, AGP 9.1.0 and its
Gradle 9.3.1 wrapper produced `BUILD SUCCESSFUL` in 33 seconds. Kotlin remains
2.3.20. The build emits an AGP tested-SDK-range warning without an AAR
metadata failure. Output: `app/build/outputs/aar/app-debug.aar` in that fixture.
Kotlin skill verification also passes.

No selected MuMu emulator was connected during this verification. Kotlin
runtime optical acceptance, Flutter Android/Web visual verification and
formal release delivery remain outstanding.

## Delivery validation on 2026-10-10

- Flutter full test suite: 271 passed.
- `flutter analyze` reported zero issues at the repository root and in the
  independent consumer project.
- The independent consumer project's 9 files passed its own checks.
- Windows Release build `1.3.3+40` completed; process 59328 opened the Luma UI
  Lab application window.
- Three obfuscated Release split APKs were built: arm7 8169463 bytes, arm64
  8723859 bytes, x64 8896261 bytes.
- On the final arm64 build, `readelf` on `libapp.so` showed no `debug_*`
  sections.
- Android/Web optical runtime verification and the formal Release remain
  pending.

As of 2026-10-10, Formal Release v1.3.3 is now published at
https://github.com/nekobyran/flutter-design/releases/tag/v1.3.3, targeting
commit 680ccaf, marked non-draft and non-prerelease, with all 11 assets
uploaded. Android/Web optical runtime acceptance and the NekoCommunity actual
first-frame optimization and deployment remain outstanding.
## Integration and verification on 2026-10-10 (v1.3.4)

- Reuses Han1mePlus's independent MIT glass library through `GlassPage` and
  `GlassTabBar.bottom`, pinned to liquid_glass_widgets 1.11.0. The upstream
  default is standard quality, implemented by `_RenderLightweightGlass` with
  a fragment shader and live backdrop blur. Premium is a separate upstream
  rendering tier; the old premium-engine assertions are not current evidence.
- Windows native integration passes: loaded lightweight shader, live blur,
  and 90,722 changed bottom-region pixels after the background changes.
  Evidence: `build/native-glass-runtime-20261010170403/evidence`.
- `settings-switches.png` in that evidence directory shows the actual Material
  thumb painter rendering check and close from `AppTheme.create`.
- Root tests: 284 passed with one stale reference mirror; that mirror was
  synchronized and both parity tests passed. The final focused suite passed
  13 tests. Root and independent consumer analysis report no issues; all nine
  consumer test files pass. Source/assets/template byte parity passes.
- Windows release and three Android ABI release builds pass. Missing upstream
  Cupertino font assets were fixed by declaring cupertino_icons 1.0.8.
  All three APKs have their libapp debug sections stripped, are aligned, and
  pass APK signature verification with the project's existing release key.
- AppSettingsSwitch Kotlin asset compiled in the existing library fixture;
  the Kotlin skill verifier passes with 22 reusable source assets.
- UI branch commits have no unique changes relative to origin/main. The two
  older main-only tooling changes are already present as commits 992222c and
  13949ca. Current component filenames match the primary worktree; its newest
  uncommitted navigation and category implementations are now included.

Native images above are RenderRepaintBoundary captures. An unobstructed actual
window capture was not completed while the primary desktop was in use. There
is one display. Android/MuMu optical acceptance is still pending; APK build
and signing success are not a claim of Android optical acceptance.

## Formal delivery on 2026-10-10

Formal Release v1.3.4 is published at
https://github.com/nekobyran/flutter-design/releases/tag/v1.3.4, targeting
0196465, non-draft and non-prerelease. All 11 assets are uploaded, including
Windows, three signed ABI APKs, the reusable package, template v22, Kotlin
assets, component index/manifest and two native rendering images.

The installed Flutter Design skill was updated forward for 20 changed files.
Each existing file matched v1.3.2 or the current release before replacement;
there were no conflicting edits. Its template ZIP matched the previous
release bytes and was updated to v22. Newly created projects therefore use
the same current assets, dependencies and theme defaults as the release.

Windows Release process 17656 remains alive with its Luma UI Lab main window.
The older user-started v1.3.3 process was preserved. No primary-worktree staged
changes or taskflow JSON files were included in these commits. The wider
multi-goal task remains active for outstanding optical acceptance work.

## Additional runtime verification on 2026-10-10

Current v1.3.4+41 public package passed the native Windows ratio suite at
`build/native-ratio-runtime-20261010172203/evidence`. It verifies 1:1 pointer
movement after drag recognition, active width 12dp, released width 4dp,
4dp after two route round trips, Escape settling, and actual pane widths
with ratios 1:6 and 6:1. This suite uses the native Windows Flutter process;
its captured images remain RenderRepaintBoundary evidence.

The material/controller/root/title/settings suite passes 27 tests, including
interruptible material transitions, the same root across route navigation,
opaque detail surfaces, equal pane headers and whole-surface page motion.
Native verification scripts now use four build workers; the ratio script
uses the same Flutter 3.47.5 and flutter-pub-cache as the release build.

The global DS script's ACP session logs now use .txt for text and .json for
JSON. The script parses successfully and fresh account-1 text/account-2 JSON
calls returned DS_ACCOUNT1_OK and DS_ACCOUNT2_OK respectively. Both Go model
routes are present. No credential was changed.

The primary display is occupied by foreground GoreBox. An availability
question is pending before switching the shared desktop for actual window
capture. The android-emulator-qa skill required by Test Application was not
found in the current catalog, skill/plugin caches or project skill packages;
MuMu index 0 remains stopped and no physical ADB device was used.

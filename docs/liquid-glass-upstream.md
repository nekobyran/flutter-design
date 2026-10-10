# Liquid glass upstream and native verification

FlutterDesign uses `liquid_glass_easy: 4.3.4` from
[AhmeedGamil/liquid_glass_easy](https://github.com/AhmeedGamil/liquid_glass_easy)
under its MIT license. The former custom glass renderer is removed.

## Public integration

Import `package:flutter_design/flutter_design.dart`. Use `AppLiquidGlassPage`
with the actual page as `body` and `AppLiquidGlassBottomBar` as
`bottomNavigationBar`. The wrapper mounts the background once and lets it
scroll below the floating navigation. Keep navigation state and callbacks in
the consumer. Do not recreate the shader or capture stack in a business page.

Impeller uses the upstream live shader backdrop. Skia/Web use the upstream
page capture supplied by `AppLiquidGlassPage`. Glass belongs to the navigation
surface; the wrapper does not apply glass to dialogs, buttons, or detail panes.
This is separate from the shared Windows Acrylic window background.

## Template propagation

The initialized template declares the upstream dependency. Template manifest
version 21 declares `pubspecDependencies.liquid_glass_easy = 4.3.4`.
`tools/update_standard_template.ps1` updates that dependency in the existing
pubspec without replacing business dependencies, asset declarations, comments,
or project identity. Its dry run does not write files or create target folders.
Package consumers obtain the dependency through FlutterDesign's own pubspec.

## Verification on 2026-10-08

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
# Basic Problem Solving

> Rule class: **ongoing**. Use this partition when a Flutter desktop/mobile app shows recurring rendering/material/template defects rather than a one-off widget bug.

## When to load
- Windows Acrylic/Mica/backdrop does not appear, flickers, leaks outside the window, or makes surfaces unreadable.
- Windows title bar/top bar shows legacy non-client frame, double title bars, wrong hit regions, or content no longer extends under the 32dp overlay.
- Desktop text looks wrong, CJK glyphs fall back inconsistently, title glyphs render poorly, or a DPI/display-scale change breaks minimum sizes or hit targets.
- Material 3 surface/container hierarchy looks inverted, too flat, or uses legacy `surfaceVariant`/screenshot colors instead of `ColorScheme` roles.
- A standard template update must propagate to projects created from `initialized_blank_flutter` without touching project identity, signing, receipts, or business code.

## Official and reference docs
- Flutter Material 3 is controlled primarily through `ThemeData.colorScheme` and `ThemeData.textTheme`, and Material 3 is default from Flutter 3.16: https://docs.flutter.dev/release/breaking-changes/material-3-default
- New Material 3 color roles include tone-based `surfaceContainer*` roles: https://docs.flutter.dev/release/breaking-changes/new-color-scheme-roles
- Flutter `ColorScheme` API documents the surface container roles used by this skill: https://api.flutter.dev/flutter/material/ColorScheme-class.html
- Flutter `Material.surfaceTintColor` documents elevation tint behavior; this skill disables tint for acrylic/overlay surfaces that already own their visual layer: https://api.flutter.dev/flutter/material/Material/surfaceTintColor.html
- Flutter Windows official docs cover Windows shell integration and owner-draw title bars: https://docs.flutter.dev/platform-integration/windows/building
- `flutter_acrylic` is the reference plugin pattern for Windows Acrylic/Mica/backdrop setup and custom-frame caveats: https://pub.dev/packages/flutter_acrylic
- `dwm` is the reference plugin pattern for Windows DWM title-bar/corner/backdrop attributes: https://pub.dev/packages/dwm
- `bitsdojo_window` is the reference plugin pattern for custom frame/title bar ownership: https://pub.dev/packages/bitsdojo_window

## Canonical files and responsibilities
| Problem | Canonical files | Required behavior |
| --- | --- | --- |
| Acrylic/Mica material | `lib/src/app.dart`, `lib/src/theme/app_theme.dart`, `lib/src/shared/platform/app_windows_backdrop_platform.dart`, `windows/runner/win32_window.cpp` | Native backdrop is requested once, high-contrast/remote/composition fall back to opaque surfaces, Flutter root/canvas/scaffold become transparent only after native success, and all app surfaces read `AppMaterialSurfaceTokens` / `AppSurfaceHierarchy`. |
| Desktop text rendering | `lib/src/theme/app_theme.dart`, `lib/src/shared/window_chrome.dart` | On Windows, apply `Microsoft YaHei` only as `fontFamilyFallback` for normal text and use Segoe Fluent/MDL2 only for caption glyphs. Do not change size, weight, height, or layout to hide glyph problems. |
| Desktop DPI | `windows/runner/win32_window.cpp`, `windows/runner/windows_shell_contract.h`, `lib/src/shared/window_chrome.dart`, `lib/src/theme/app_page_transitions.dart` | Use Flutter/Win32 DPI helpers for logical-to-physical conversion, process `WM_DPICHANGED` by applying Windows' suggested rect, snap route translations to the device pixel grid, and keep the 32dp title overlay injected through `MediaQuery`. |
| Material hierarchy color | `lib/src/theme/app_theme.dart`, `lib/src/shared/widgets/adaptive_navigation_bar.dart`, `lib/src/shared/widgets/adaptive_master_detail_layout.dart`, `lib/src/pages/settings/settings_page.dart` | Use `surface`, `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh`, and explicit custom `ThemeExtension`s. Do not hard-code page-specific screenshot colors. |
| Top/title bar rendering | `lib/src/shared/windows_app_shell.dart`, `lib/src/shared/window_chrome.dart`, `windows/runner/win32_window.cpp`, `windows/runner/flutter_window.cpp` | The title bar is a transparent overlay, native `WS_CAPTION` and non-client painting are suppressed, caption visuals are Flutter-painted, hit testing remains native, and content paints from y=0. |
| Standard-template propagation | `skill-package/flutter-app-design/standard_template_manifest.json`, `skill-package/flutter-app-design/tools/update_standard_template.ps1`, `skill-package/flutter-app-design/templates/initialized_blank_flutter/.flutter-app-design-template.json` | Only listed standard files are copied into receipt-marked projects. Never copy signing material, receipts, project identity, business pages, build caches, or `.dart_tool`. |

## Troubleshooting flow
1. Confirm the project has a valid `.flutter-app-design-init.json` receipt and identify whether the issue belongs to Windows shell, theme, controls, or template propagation.
2. Inspect the canonical files above before creating new wrappers. Prefer fixing tokens/adapters once over patching individual pages.
3. For Acrylic/Mica: verify native support first, then check Flutter transparency. Never enable transparent Flutter surfaces if native backdrop setup failed.
4. For text: check theme fallback first. Do not set global `fontFamily` to a CJK font; only fallback missing glyphs.
5. For DPI: validate native logical/physical conversion and pixel-snapped Flutter transforms; do not compensate with arbitrary scale factors in widgets.
6. For Material colors: map page roles to `ColorScheme` surface containers and `ThemeExtension`s. If a color is copied from a screenshot, replace it with a semantic role.
7. For title bar: verify native `WS_CAPTION` removal and non-client suppression before changing Flutter layout.
8. For template propagation: run `skill-package/flutter-app-design/tools/update_standard_template.ps1 -Root <projects-root> -WhatIfOnly` first, then rerun without `-WhatIfOnly`.

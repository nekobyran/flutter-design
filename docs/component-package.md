# FlutterDesign component package contract

Package integration version: `1.4.1+43`.

Consumers import only:

```dart
import 'package:flutter_design/flutter_design.dart';
```

No `lib/src/` path is part of the supported API.

## Public package surface

| Source area | Current contract |
|---|---|
| `lib/src/shared/widgets` | 34 reusable widget libraries; all are exported by `lib/flutter_design.dart`. |
| `lib/src/shared/window_chrome.dart` | Public `WindowChrome` and Windows caption visual contract. |
| `lib/src/shared/windows_app_shell.dart` | Public `AppWindowsShell`; composes `WindowChrome` with the layered Escape policy. |
| `lib/src/shared/app_escape_dispatcher.dart` | Public shared Escape dispatcher and handler type. |
| `lib/src/shared/platform` | Dynamic-island, file-browser, open-with, platform-profile, and Windows-backdrop ports are public; `AppWindowsBackdropController` and `MethodChannelAppWindowsBackdropPlatform` are exported by `lib/flutter_design.dart`. Wallpaper-byte helpers and the Web user-agent conditional-import helpers are implementation details. Showcase-only helpers are excluded from reusable mirrors. |
| `lib/src/motion`, `lib/src/theme`, `lib/src/package` | Motion, theme/tokens, independent page transitions, detachable sessions, and tabbed-workspace ownership are public through the barrel. |
| `plugin/flutter_design_windows` | Nested Flutter Windows plugin carrying the caption hit-testing, DWM material, frame rules, the window-chrome host, the open-with bridge and the dynamic-island bridge. Consumers receive it transitively through the `flutter_design` path dependency; a stock consumer runner copies no native host source. |

Named package APIs include:

| Consumer need | Public API |
|---|---|
| Windows application shell | `AppWindowsShell`, `WindowChrome`, `WindowsBackdropMaterial`, `AppAcrylicMaterial` |
| Windows backdrop controller | `AppWindowsBackdropController`, `MethodChannelAppWindowsBackdropPlatform` |
| Adaptive navigation | `AppAdaptiveNavigationBar`, `AppDestination`, `AppNavigationQuickAction` |
| Action menu | `AppAdaptiveActionMenu` and menu item/submenu/divider types |
| Anchored dropdown / card morph | `AppAnchoredDropdown`, `AppDropdownItem`, `AppCardMorphRevealTransition`, `AppStaggeredFadeReveal`, `AppFadeExpandTransition` |
| Master-detail and sidebar layouts | `AppAdaptiveMasterDetailLayout`, `AppSidebarLayout`, `AppSidebarMasterDetailLayout` |
| Responsive content density | `AppResponsiveGrid`, `AppResponsiveGridItemSizing`, `AppResponsiveGridLayout` |
| Conversation/project sidebar | `AppAdaptiveConversationSidebar` |
| Material dialog | `showAppMaterialDialog`, `AppMaterialDialogRoute`, `AppMaterialNameDialog` |
| File picker / Open With | `AppFilePickerButton`, `AppMoreWaysToOpenButton` and their public platform ports |
| Dynamic island | `AppDynamicIslandMessage`, controller/data/motion, external platform contract |
| Seamless card | `AppSeamlessCard`, `showAppSeamlessCard` |
| Toast | `AppToastScope`, `AppToastHost`, `AppToastController`, `AppToastData` |
| Image viewer/editor | `AppImageViewerEditor`, `AppImageEditState` |
| Video / music / text | `AppVideoPlayer`, `AppMusicPlayer`, `AppTextEditor` |
| Wavy progress | `AppWavyProgressIndicator.linear`, `AppWavyProgressIndicator.circular` |
| Detachable session | `AppDetachableSessionRegistry` and session/identity/attachment types |
| Tabs and host windows | `AppTabbedWorkspaceController`, `AppWorkspaceTab`, `AppWorkspaceTabIdentity` |
| Theme and transitions | `AppTheme`, `AppUiTokens`, `AppIndependentPageTransitionsBuilder`, `AppIndependentPageRoute` |

`AppToastScope` is the single feedback entry point for a host application. It is
installed above the navigator so every route shares one controller, while
`AppToastHost` renders the three toast families inside the application shell so
a top-right toast clears the Windows caption instead of covering it. Toasts
paint on `colorScheme.inverseSurface` rather than on a material surface, so they
stay opaque while the desktop material is live.

## Card sizing

Uniform catalogs keep using `AppResponsiveGrid` without `itemSizingBuilder`.
For mixed content, each item can declare its own width constraints and height:

```dart
AppResponsiveGrid(
  itemCount: cards.length,
  itemSizingBuilder: (context, index) => AppResponsiveGridItemSizing(
    minWidth: 220,
    preferredWidth: cards[index].isMedia ? 420 : 280,
    maxWidth: 520,
    aspectRatio: cards[index].isMedia ? 16 / 9 : null,
    height: cards[index].isMedia ? null : 180,
    flex: cards[index].isMedia ? 2 : 1,
  ),
  itemBuilder: (context, index) => buildCard(cards[index]),
)
```

Rows preserve item order, choose a grouping near each card's preferred width,
and distribute available width by `flex` within each card's minimum/maximum.
A viewport narrower than a card's minimum constrains the card to the viewport.
Explicit `height` takes precedence over `aspectRatio`; when both are omitted,
the grid uses `itemExtent`. `AppResponsiveGridLayout.itemRects` reports every
card's actual bounds. Flutter retains lazy construction and mounted item state
through interrupted reflow, including mixed/uniform mode changes and RTL.

The sliver geometry follows Flutter's `SliverGridLayout` contract and the indexed
geometry pattern in MIT [flutter_staggered_grid_view](https://github.com/letsar/flutter_staggered_grid_view).
The Kotlin source asset `AppResponsiveCardGrid.kt` shares the sizing algorithm
and motion curve, using Foundation `Layout`. It composes all items and is for
bounded collections; it does not claim lazy construction.

## Canonical mirrors

Reusable package code has one source of truth under `lib/src/`. The skill assets mirror the same relative directory structure under `skill-package/flutter-app-design/assets/`:

- 58 reusable Dart source files are mirrored byte-for-byte.
- Showcase-only application helpers are not mirrored.
- The old flattened `assets/widgets/`, `assets/platform/`, root `assets/app_ui_tokens.dart`, root dynamic-island platform duplicate, and the 5 migrated runner files (`dynamic_island_message_bridge.{cpp,h}`, `open_with_bridge.{cpp,h}`, `windows_shell_contract.h`) are intentionally removed from runner assets and template after verifying no CMake/include callers remain.
- The native Windows implementation is owned by `plugin/flutter_design_windows/**` and ships inside the package archive (13 published files; the local `pubspec.lock` stays out of the archive). `assets/windows/runner/**` publishes exactly the five stock Flutter host files that an initialized project owns (`CMakeLists.txt`, `flutter_window.{cpp,h}`, `win32_window.{cpp,h}`), the template runner carries the same five, and the repository-root `windows/**` is the stock template host, which is deliberately not published.

The open-with chooser is a mirror with a contract, not free-form code: the dialog keeps the target file name and full path in a header row above the handlers, and lays the handlers out with `AppResponsiveGrid` so the column count follows the available width (up to 10 columns in the desktop dialog, 6 in the compact layout). A forward sync had dropped both — the grid became a fixed three-column `GridView.builder` and the file header disappeared — which also broke the byte-for-byte mirror. The header, the handler card and the `AppResponsiveGrid` layout are restored in `lib/src/`, in the asset mirror and in the template mirror, and those copies are byte-identical again (13349 B each, six copies).

`component_index.json` points only at these canonical asset mirrors. It describes which public component to use, not the component's internal geometry, timing, constructor defaults, or animation parameters.

## Delivery channels

FlutterDesign has two distinct delivery surfaces and they must not be conflated.

### Dart package and Windows plugin delivery

A package dependency delivers `lib/**`, the public Dart API, and the nested Windows plugin. `WindowChrome`, `AppWindowsShell`, `WindowsBackdropMaterial`, `AppAcrylicMaterial`, `AppWindowsBackdropController`, and `MethodChannelAppWindowsBackdropPlatform` are available through the public barrel.

The UI package depends on its own Windows plugin: `pubspec.yaml` declares `flutter_design_windows: path: plugin/flutter_design_windows`, so the caption host, the DWM material, the frame rules, the open-with bridge and the dynamic-island bridge arrive through the normal Flutter plugin graph and are registered by the generated plugin registrant. A consumer adds the single `flutter_design` path dependency and runs `flutter pub upgrade flutter_design`; the nested plugin resolves transitively. Native plugin changes require a full Windows rebuild — a hot reload is not sufficient. Git dependencies stay pinned by the consumer lockfile until dependency resolution or an upgrade moves them.

Publishing the package publishes the plugin. The archive contains `plugin/flutter_design_windows/**` (13 files), while the repository-root `windows/**` is the stock template host and is deliberately excluded by the `/windows/` entry in `.pubignore` and `.gitignore`. Those entries must stay: publishing the root host would drag the Flutter SDK caches under `windows/flutter/ephemeral/**` into the archive. Only the root `windows/` path is excluded — the nested `plugin/flutter_design_windows/windows/**` is unaffected and keeps shipping.

### Standard-template delivery

`standard_template_manifest.json` is the source-controlled update contract for initialized projects. It contains the complete reusable Dart mirror, the stock Windows runner files the project owns, and the nested plugin sources.

The initialized template carries the same nested plugin and the same relative path dependency, so a template-created project advances the native implementation through a normal dependency update rather than a copied runner snapshot. The template ships `plugin/flutter_design_windows/**` and declares `flutter_design_windows: path: plugin/flutter_design_windows`, so a template-created project links the plugin exactly like this repository does.

`tools/update_standard_template.ps1` requires a valid FlutterDesign initialization receipt and updates only manifest-listed files that the project still owns as standard template files. Project identity, signing material, business code, caches, and other non-standard files remain outside the update surface.

The initialized template includes `.flutter-app-design-template-ownership.json`,
which records the exact upstream contents and explicit `owned`/`fork` status.
The updater compares the previous template, current project and new upstream,
following the baseline comparison used by [Copier updates](https://github.com/copier-org/copier/blob/master/docs/updating.md).
Unchanged managed files advance; customized files and local deletions are kept
as forks. Matching current upstream contents allows a file to become owned
again. Custom dependency versions stay unchanged. This uses content comparison
without hashes. A partial upgrade records its forks without claiming a complete
template version upgrade.

`standard_template_manifest.json` publishes each managed dependency as its real
YAML value: a hosted dependency stays a version scalar such as `1.11.0`, and a
dependency that resolves inside the repository is published as a YAML mapping
fragment such as `{path: plugin/flutter_design_windows}`. The updater adds a
manifest dependency the project does not declare yet, advances an owned value,
and keeps a consumer's own version, path target, or comment untouched as a
fork. A dependency that already equals the manifest value is left exactly as
written, so the block mapping form and the inline flow form both stay stable
across runs.

Existing projects bootstrap their comparison baseline from the previously
recorded release archive using authenticated GitHub CLI (`gh` on PATH, or
`-GitHubCli` with its executable path), including private repositories. If no release provenance is recorded, supply the exact
previous template using `-BaselineTemplateRoot`, or its release using
`-BaselineReleaseTag`. The updater reports `NeedsBaseline` and leaves files
unchanged when it cannot establish the previous template. `-WhatIfOnly` does
not write or download files; supply a local baseline for an old project's dry run.

```powershell
pwsh -File skill-package/flutter-app-design/tools/update_standard_template.ps1 `
  -Root D:/vibecoding/project/my-app -WhatIfOnly
```

Template maintainers run `command/Sync-StandardTemplate.ps1` to synchronize
manifest files, generate ownership contents and rebuild the archive.

This is how already initialized projects advance the stock runner files they still own. Native caption, backdrop, open-with and dynamic-island fixes reach them only through the plugin dependency: the runner mirror no longer carries a bridge or the shell contract header, so a project has exactly one native owner and never a runner bridge beside the plugin window subclass.

## Workspace lifecycle contract

A detachable workspace session is keyed by an immutable `AppSessionIdentity`. Tab, session, source, and detached-host identities are unique within one controller. Restored state rejects duplicate identities and a non-existent selected identity instead of silently rewriting ownership.

`AppTabbedWorkspaceController` is the package-to-mainline boundary for tabs and multi-window hosts. `detachTabToWindow` uses a two-phase ownership transaction: reserve source/target, open a pending host while the source still owns the tab, remove the source only after the target is valid, then attach the pending host. Open/attach failures preserve or restore source ownership before pending-host cleanup.

The host remains an abstract port. Package state does not store `Widget`, `BuildContext`, or a concrete window-plugin handle as transferable business state. Window geometry defaults and constraints are defined by package/native shell tokens and tests rather than duplicated in this document.

Normal tab and detached-window closes are asynchronous ownership operations. Dirty tabs are vetoed unless the configured close guard allows them; native hosts may also veto. Successful logical close disposes the owned source at most once. Controller disposal is the final forced-cleanup boundary.

## Verification

Run from the repository root:

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1
```

The gate covers formatting, root analysis/tests, an independent package consumer that imports only the public barrel, package publish validation, mirror/template/native parity, and creation of `build/package/flutter_design-<version>.zip`.

The package archive contains `lib/**`, `plugin/flutter_design_windows/**` (13 files: the plugin pubspec, its CMake build, the plugin entry point, the chrome host, the DWM material bridge, the open-with bridge, the dynamic-island bridge and the shell contract header), plus the FlutterDesign skill root, component index, standard-template manifest, canonical assets, references, scripts, and updater tools. The repository-root `windows/**` is not part of the archive. The complete initialized blank template remains a separate template/release artifact.

A stable app/package release is cut only after package, Acrylic/Material, Windows DPI/text/caption, Android, motion, template parity, and release-artifact verification pass from the same final mainline commit.

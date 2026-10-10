# FlutterDesign component package contract

Package integration version: `1.4.0+42`.

Consumers import only:

```dart
import 'package:flutter_design/flutter_design.dart';
```

No `lib/src/` path is part of the supported API.

## Public package surface

| Source area | Current contract |
|---|---|
| `lib/src/shared/widgets` | 31 reusable widget libraries; all are exported by `lib/flutter_design.dart`. |
| `lib/src/shared/window_chrome.dart` | Public `WindowChrome` and Windows caption visual contract. |
| `lib/src/shared/windows_app_shell.dart` | Public `AppWindowsShell`; composes `WindowChrome` with the layered Escape policy. |
| `lib/src/shared/app_escape_dispatcher.dart` | Public shared Escape dispatcher and handler type. |
| `lib/src/shared/platform` | Dynamic-island, file-browser, and open-with ports are public. Windows-backdrop channel and wallpaper-byte helpers are implementation details. Showcase-only helpers are excluded from reusable mirrors. |
| `lib/src/motion`, `lib/src/theme`, `lib/src/package` | Motion, theme/tokens, independent page transitions, detachable sessions, and tabbed-workspace ownership are public through the barrel. |

Named package APIs include:

| Consumer need | Public API |
|---|---|
| Windows application shell | `AppWindowsShell`, `WindowChrome`, `WindowsBackdropMaterial`, `AppAcrylicMaterial` |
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
| Toast | `AppToastHost`, `AppToastController`, `AppToastData` |
| Image viewer/editor | `AppImageViewerEditor`, `AppImageEditState` |
| Video / music / text | `AppVideoPlayer`, `AppMusicPlayer`, `AppTextEditor` |
| Wavy progress | `AppWavyProgressIndicator.linear`, `AppWavyProgressIndicator.circular` |
| Detachable session | `AppDetachableSessionRegistry` and session/identity/attachment types |
| Tabs and host windows | `AppTabbedWorkspaceController`, `AppWorkspaceTab`, `AppWorkspaceTabIdentity` |
| Theme and transitions | `AppTheme`, `AppUiTokens`, `AppIndependentPageTransitionsBuilder`, `AppIndependentPageRoute` |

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

- 50 reusable Dart source files are mirrored byte-for-byte.
- Showcase-only application helpers are not mirrored.
- The old flattened `assets/widgets/`, `assets/platform/`, root `assets/app_ui_tokens.dart`, and root dynamic-island platform duplicate are intentionally removed.
- Ten standard Windows runner files are mirrored under `assets/windows/runner/`, including the caption/backdrop shell and the dynamic-island/open-with bridges.

`component_index.json` points only at these canonical asset mirrors. It describes which public component to use, not the component's internal geometry, timing, constructor defaults, or animation parameters.

## Delivery channels

FlutterDesign has two distinct delivery surfaces and they must not be conflated.

### Dart package delivery

A package dependency delivers `lib/**` and therefore the public Dart API. `WindowChrome`, `AppWindowsShell`, and `WindowsBackdropMaterial` are available through the public barrel.

The package is not a Flutter Windows plugin and cannot rewrite an existing consumer's `windows/runner/**` merely because the dependency revision changes. Git dependencies also remain pinned by the consumer lockfile until dependency resolution or upgrade moves them.

### Standard-template delivery

`standard_template_manifest.json` is the source-controlled update contract for initialized projects. It contains the complete reusable Dart mirror plus the managed Windows runner sources required by the caption/backdrop/open-with/dynamic-island shell.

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

This is the path that propagates native caption fixes to already initialized projects until the Windows host code is moved into a true plugin/subclass architecture.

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

The package archive contains `lib/**` plus the FlutterDesign skill root, component index, standard-template manifest, canonical assets, references, scripts, and updater tools. The complete initialized blank template remains a separate template/release artifact.

A stable app/package release is cut only after package, Acrylic/Material, Windows DPI/text/caption, Android, motion, template parity, and release-artifact verification pass from the same final mainline commit.

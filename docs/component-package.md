# FlutterDesign component package contract

Package integration version: `1.2.4+29`.

Consumers import only:

```dart
import 'package:flutter_design/flutter_design.dart';
```

No `lib/src/` path is part of the supported API.

## Source inventory and mapping

| Source area | Count | Package contract |
|---|---:|---|
| `lib/src/shared/widgets` | 22 | All 22 component libraries are exported by `lib/flutter_design.dart`. |
| `lib/src/shared/platform` | 5 | Dynamic-island, file-browser, and open-with contracts are public. Windows backdrop and showcase demo helpers stay internal. |
| `skill-package/flutter-app-design/assets/widgets` | 23 | Mirrors the 22 runtime widgets and adds the documented independent-page transition asset. Runtime transitions are exported from `lib/src/theme/app_page_transitions.dart`. |

Named mappings required by the package:

| Consumer name | Public API |
|---|---|
| Dynamic island | `AppDynamicIslandMessage`, controller/data/motion, external platform contract |
| Material dialog | `showAppMaterialDialog`, `AppMaterialDialogRoute`, `AppMaterialNameDialog` |
| Seamless card | `AppSeamlessCard`, `showAppSeamlessCard` |
| Toast | `AppToastHost`, `AppToastController`, `AppToastData` |
| Image viewer/editor | `AppImageViewerEditor`, `AppImageEditState` |
| Music player | `AppMusicPlayer`, `AppMusicPlayerState`, `AppMusicRepeatMode` |
| Text editor | `AppTextEditor` |
| Detachable session | `AppDetachableSessionRegistry`, session/identity/attachment types |
| Tabs and host windows | `AppTabbedWorkspaceController`, `AppWorkspaceTab`, `AppWorkspaceTabIdentity` |
| Wavy progress | `AppWavyProgressIndicator.linear`, `AppWavyProgressIndicator.circular` |
| Liquid glass bottom navigation | `AppLiquidGlassBottomBar` |

The public barrel also exposes the adaptive navigation, action menu, master-detail,
multi-select, page header/category, sidebar, file picker, open-with, video player,
Material theme, and independent-page transition contracts.

## Lifecycle contract

A detachable workspace session is keyed by an immutable `AppSessionIdentity`.
Tab, session, source, and detached-host identities are unique within one
controller. Restored state rejects duplicate ids and a non-existent selected id
instead of silently rewriting ownership.

`AppTabbedWorkspaceController` is the package-to-mainline boundary for tabs and
multi-window hosts. `detachTabToWindow` uses a two-phase ownership transaction:
it reserves the tab/session/target, asks the consumer-provided
`AppWorkspaceWindowHost` to open a pending host while the source still owns the
tab, removes the source only after the pending target is valid, then attaches the
pending host. Host-open failures leave the source untouched. Host-attach failures
restore the original tab order, selection, session source, and attachment before
rolling back the pending host. A rollback cleanup error is reported separately
without replacing the primary failure or sacrificing source restoration.

The window host is an abstract port; package state never stores a `Widget`,
`BuildContext`, or a concrete window-plugin handle as transferable business
state. Pending and committed target ids cannot be reused. Window size is passed
in logical pixels and is clamped to `AppWorkspaceWindowConstraints`; the Windows
default/minimum contract is 1301x855dp / 720x560dp.

Normal tab and detached-window closes are asynchronous ownership operations.
Dirty tabs are vetoed unless the configured close guard explicitly allows them,
and a detached native host may independently veto its close. Vetoes and host
errors preserve ownership. A successful logical close disposes the source at
most once. Controller `dispose` is the final forced-cleanup boundary: pending
hosts are rolled back, committed hosts are destroyed without waiting for a user
veto, and every still-owned source is disposed once. `reattachWindow` preserves
the stable session identity and dirty state while closing the detached host
before the deterministic local attach. Reorder uses final-index semantics and
rejects negative or end-exclusive indices without mutation.

## Verification

Run from the repository root:

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1
```

The independent consumer has its own `pubspec.yaml` and imports only the public
barrel. The command gates formatting, root analysis/tests, consumer resolution,
consumer analysis/tests, package publish validation, and creation of the consumable
`build/package/flutter_design-<version>.zip` archive. Package CI uploads that
archive as the `flutter-design-package` artifact.

## App release dependency

The stable app/package release is cut only after package, Acrylic/Material, Windows DPI/text, Android landscape, motion, and release-artifact verification pass from the same final mainline commit.
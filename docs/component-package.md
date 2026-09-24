# FlutterDesign component package contract

Package integration version: `1.2.2+27`.

Consumers import only:

```dart
import 'package:flutter_design/flutter_design.dart';
```

No `lib/src/` path is part of the supported API.

## Source inventory and mapping

| Source area | Count | Package contract |
|---|---:|---|
| `lib/src/shared/widgets` | 21 | All 21 component libraries are exported by `lib/flutter_design.dart`. |
| `lib/src/shared/platform` | 5 | Dynamic-island, file-browser, and open-with contracts are public. Windows backdrop and showcase demo helpers stay internal. |
| `skill-package/flutter-app-design/assets/widgets` | 22 | Mirrors the 21 runtime widgets and adds the documented independent-page transition asset. Runtime transitions are exported from `lib/src/theme/app_page_transitions.dart`. |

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

The public barrel also exposes the adaptive navigation, action menu, master-detail,
multi-select, page header/category, sidebar, file picker, open-with, video player,
Material theme, and independent-page transition contracts.

## Lifecycle contract

A detached session is keyed by an immutable `AppSessionIdentity`. Removing its
source clears the source payload but does not remove or replace the session. A
reattach updates the source binding on the same session instance. Closing a
detached window transitions the session to `closed` and removes it from the
registry.

`AppTabbedWorkspaceController` is the package-to-mainline boundary for tabs and
multi-window hosts. It owns tab order and selection while the existing registry
owns session identity. `detachTab` removes the source tab, marks the source
unavailable, and returns the same session for the host to place in a native
window. `reattachWindow` binds that session to a new source tab without changing
its identity. The main application remains responsible for creating, focusing,
and closing native windows.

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

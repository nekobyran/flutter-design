# FlutterDesign component package contract

Release version: `1.2.0+25`.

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

The public barrel also exposes the adaptive navigation, action menu, master-detail,
multi-select, page header/category, sidebar, file picker, open-with, video player,
Material theme, and independent-page transition contracts.

## Lifecycle contract

A detached session is keyed by an immutable `AppSessionIdentity`. Removing its
source clears the source payload but does not remove or replace the session. A
reattach updates the source binding on the same session instance. Closing a
detached window transitions the session to `closed` and removes it from the
registry.

## Verification

Run from the repository root:

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1
```

The independent consumer has its own `pubspec.yaml` and imports only the public
barrel. The command gates formatting, root analysis/tests, consumer resolution,
consumer analysis/tests, and package publish validation.

## App release dependency

The stable app/package release is cut only after package, Acrylic/Material, Windows DPI/text, Android landscape, motion, and release-artifact verification pass from the same final mainline commit.

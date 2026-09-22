# FlutterDesign package contract

## Stable entry points

Consumers use public barrels only:

```dart
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
```

No `lib/src/` path is a supported external API.

## flutter_design_ui

The UI package owns:

- `FdTheme`, `FdSurfaceTheme`, `FdTypography`, `FdPixelGrid`, `FdDesktopMetrics`;
- all 22 app-owned controls, including FilePicker/OpenWith typed contracts;
- independent-page transitions;
- `AppMotionSpec`, `AppMotionController`, `MorphProgress`, `AppMotionStepper`, and reusable motion scenes.

Platform IO, MethodChannel decoding, Windows HWND/native backdrop, Android overlay permission, and application settings persistence remain outside this package.

## flutter_design_workspace

The workspace package owns provider-neutral tab/session/transfer contracts. A detach is a two-phase ownership transfer: reserve the exact tab, open a pending host, remove the exact source tab, then attach the durable session. Reattach reserves the destination ID and waits for actual OS-window closure before restoring the same session.

`FdDesktopTabBackend` and `runFdWorkspaceDesktopApp` wrap the current `multiview_desktop` provider. Application code should not spread provider APIs beyond this boundary.

## Compatibility wrappers

Root `lib/src/shared/widgets/*` files may re-export package APIs for repository compatibility. They are not second implementations and must not regain component ownership.

## Verification

The independent consumer under `tool/package_consumer_smoke` resolves, analyzes, and tests against public barrels only. Package-level smoke tests cover surface modes, reduced motion, FilePicker/OpenWith injection, adaptive navigation, shared motion, and workspace transfer contracts.

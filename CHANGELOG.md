# Changelog

## Unreleased

- Split the reusable design runtime into canonical `flutter_design_ui` and `flutter_design_workspace` workspace packages with independent public consumer smoke coverage.
- Packageized all 22 app-owned Flutter controls, including self-drawn FilePicker and More Ways to Open, while leaving IO/MethodChannel adapters in the root platform layer.
- Added neutral opaque Material 3 surfaces plus an explicit Windows backdrop surface mode, system Acrylic/backdrop fallback state, per-view secondary-window integration, and transparent route/chrome composition.
- Added Windows Segoe UI + Microsoft YaHei-only glyph fallback, physical-pixel hairlines, finite-DPR pixel-grid utilities, and native fractional-DPI caption rounding.
- Added transactional multi-window tabs with durable sessions, insertion-slot reorder, pending detach hosts, actual-close lifecycle, destination reservations, manual-close handling, `canClose` semantics, orphan cleanup, and 720x560 detached-window minimums.
- Added one shared adaptive-navigation controller for portrait bottom bar and landscape sidebar, including app icon/title header, quick-action capsule, icon+title destinations, moving selection indicator, reverse motion, reduced motion, and top-level state retention.
- Added shared `AppMotionSpec` / `AppMotionController` / `MorphProgress` primitives, fixed-step integration, eight reusable motion scenes, and matching Flutter/Kotlin motion tokens.
- Unified CLI, MCP, and CI on `tool/flutter_design_domain.dart`, including machine-readable child exit codes, public consumer/template gates, bounded root-test host recovery, Android Release, and Windows Release actions.
- Added deterministic blank-template ZIP synchronization/parity verification and refreshed the vNext template archive.
- Updated Flutter/Kotlin design references and the pinned MIT emilkowalski animation-audit index.

### Release status

This section is intentionally **Unreleased** until hosted-runner provisioning allows the current final commit to execute all quality, Android Release, Windows Release, template, and initialization verification gates. The project receipt is not refreshed on blocked/failed verification.

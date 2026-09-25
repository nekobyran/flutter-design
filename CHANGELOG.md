## 1.2.2+27

- Reworked detachable tabs/windows into a two-phase ownership transaction with target reservation, pending-host open, source removal, attach/rollback, close veto, unsaved-data/dispose guarantees, deterministic duplicate-id/reorder handling, async drag failure results, and shared 720x560dp minimum-window enforcement.
- Removed the legacy title-bar DWM glass fallback and stopped hot activate/resize/DPI messages from reapplying the system backdrop, eliminating the observed Windows Acrylic flash path.
- Made sidebar and navigation indicator retargeting use bounded interruptible cubic motion with no retained spring velocity or endpoint overshoot.
- Kept the shared Flutter/Kotlin adaptive navigation, opaque Acrylic overlays, Material hierarchy, DPI/font fallback, detachable sessions, motion package, and animation skill reference on the same release baseline.

## 1.2.1+26


- Added the public `AppTabbedWorkspaceController` contract that coordinates tab order and selection with stable detachable-session identities across host-owned windows.
- Kept declared Flutter Design rule assets in the package archive while excluding duplicate component/template sources.

## 1.2.0+25

- Added the stable `package:flutter_design/flutter_design.dart` public barrel, independent consumer smoke, package CI gate, and detach/reattach session contract.
- Added a shared motion system (`AppMotionSpec`, `AppMotionController`, `MorphProgress`) with interruptible spring retargeting, reduced-motion handling, long-frame clamping, fixed-step integration, and eight reusable scene families.
- Added auditable animation-design guidance with pinned MIT provenance for `emilkowalski/skills`; no third-party implementation code is vendored.
- Reworked adaptive navigation into one shared sidebar/bottom-bar state model with orientation switching, persistent destination state, landscape header/quick capsule, icon+title destinations, and curved moving selection indicator.
- Added Windows system backdrop integration with opaque dialog/menu tonal surfaces, transparent title-bar/root composition, high-contrast/remote/composition fallback, and native backdrop state synchronization.
- Added Material surface hierarchy tests, Windows 125%/150% DPI and Chinese font-fallback coverage, and Android fixed-landscape regression coverage.
- Unified MCP and CLI automation contracts and bounded Flutter test-host recovery.

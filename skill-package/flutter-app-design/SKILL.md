---
name: flutter-app-design
description: 'Use when Flutter or Material 3 work affects UI, adaptive layout, controls, navigation, motion, Windows, Android, or Flutter-Rust client boundaries; requires receipt-gated initialization and minimal routing.'
---

## Trigger Conditions

Use for Flutter client UI, Material 3, themes, controls, navigation, pages, adaptive layout, motion, Windows/Android behavior, and Flutter-Rust client boundaries.

Initialization is required for first creation/bootstrap; missing, malformed, invalid, or stale receipt; requested platform addition; or an initialization-owned migration. All other work is routine, requires a valid current receipt, and must not load Initialization.

## Commands

- **Initialization**: apply Receipt gate before feature work.
- **Routine**: validate the receipt, then apply Partition router.
- **Inputs**: templates may accelerate setup but never replace the project receipt; use `assets/samples/standard_adaptive_page.dart` and only needed `assets/widgets/` items.
- **Localization**: regenerate `references/SKILL.zh-CN.md` from this final root as a non-canonical mirror; never route to or embed it.

## Rule Properties

Rules are **initialization-only**, **ongoing**, or **conditional/migration**. Each declares **Priority**, **Scope**, **Conditions**, **Action**, and **Evidence**.

## Rules

### Receipt gate

**Priority**: Critical

**Scope**: Initialization, receipt validity, reinitialization.

**Conditions**: Any Initialization trigger above.

**Action**: Complete `references/initialization.md`, including Verification. Accept `.flutter-app-design-init.json` only with `schemaVersion: 1`, `skillMarker: flutter-app-design@init-1`, `state: complete`, all requested platforms, non-empty `completedChecks`, and `projectIdentityMaterialized: true`; Android scope also requires `androidReleaseSigningMaterialized: true`. Only Initialization owns receipt creation/invalidation/migration, signing, identity, and other one-time executable contracts. Write/refresh a complete receipt only after all required checks pass; on failure stop feature work and leave it unchanged. A reusable baseline receipt is invalid for the created project.

**Evidence**: Record trigger or valid-current status, Verification result, platforms, completed checks, and receipt write/refresh/unchanged status.

### Partition router

**Priority**: Critical

**Scope**: Canonical domain routing and minimal loading.

**Conditions**: Every task after receipt classification.

**Action**: Route only through this table; never copy partition rules into this root.

| Need | Load |
| --- | --- |
| Initialization trigger | `references/initialization.md` |
| Architecture, theme, Material 3, color, Flutter-Rust boundary | `references/architecture-theme.md` |
| Controls, menus, dialogs, selection, bars, navigation | `references/controls-navigation.md` |
| Pages, settings, master-detail, layout hierarchy | `references/pages-layout.md` |
| Motion policy, curves, performance, reduced motion | `references/motion-core.md` |
| Drag, swipe, spring, velocity, rubber-band | `references/motion-gesture.md` |
| Component/dialog/menu/tooltip/toast recipes | `references/motion-recipes.md` |
| Page/sidebar/content/master-detail transitions | `references/motion-navigation.md` |
| Motion review, audit, vocabulary, validation | `references/motion-review.md` |
| Android/mobile, edge-to-edge, delivery, high refresh | `references/mobile.md` |
| Windows shell/title bar, native input, desktop interaction | `references/desktop.md` |
| Basic problem solving: Acrylic/Mica, DPI, desktop text, Material hierarchy, top bar, standard-template propagation | `references/basic-troubleshooting.md` |

Single-domain work loads only this root, the receipt, and one smallest partition. Cross-domain work loads only the smallest necessary set. Valid-current routine work never loads Initialization merely because setup provisioned an item.

**Evidence**: Record receipt status and loaded partitions; justify each cross-domain partition or Initialization load.

### Specialist boundary

**Priority**: High

**Scope**: Responsibilities shared with specialist skills.

**Conditions**: Work includes workflow/evidence, server, API, Web, deployment, or concerns beyond Flutter client UI semantics.

**Action**: This skill owns Flutter client UI. CodexMax owns workflow/evidence. `server-design` owns server/API/Web/deployment. Consult canonical owners without copying their rules.

**Evidence**: Identify the Flutter partition, external owner, and applied boundary.

## Workflow

1. Classify Initialization vs routine; inspect receipt and requested platforms.
2. If triggered, complete Receipt gate and stop on Verification failure.
3. If valid-current, apply Partition router without Initialization.
4. Preserve project/shared primitives and one Widget Tree, state, model, and callbacks across adaptive presentations.
5. Run routed validation and project Verification; if invalidated, return to step 2.
6. Record receipt status, partitions, results, and reasons for reinitialization/expanded routing.

## Validation

- **Structure**: valid frontmatter; required section order; exactly three five-property rules; English UTF-8 root; size <= 6144 bytes.
- **Routes**: exactly 12 resolvable canonical destinations; no source/upstream attribution partition, deprecated route, old `motion.md`, or copied domain rules.
- **Receipt**: cover current, missing/malformed/stale, platform addition, migration, Android conditional signing, failed Verification, and baseline reuse.
- **Loading**: one domain = root + receipt + one smallest partition; cross-domain = smallest set; triggered Initialization is complete; routine never reloads it.
- **Localization**: `references/SKILL.zh-CN.md` mirrors this final root, is non-canonical, and is not a route.
- **Boundary**: Flutter UI, workflow/evidence, and server-side concerns stay with their canonical owners.

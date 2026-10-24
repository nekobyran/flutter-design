---
name: flutter-app-design
description: 'Use when Flutter or Material 3 work affects UI, adaptive layout, controls, navigation, motion, Windows, Android, or Flutter-Rust client boundaries; requires receipt-gated initialization and minimal routing.'
---

## Trigger Conditions

Use for Flutter client UI, Material 3, themes, controls, navigation, pages, adaptive layout, motion, Windows/Android behavior, and Flutter-Rust client boundaries.

Initialization is required for first bootstrap, invalid/missing/stale receipt, platform addition, or an initialization-owned migration. Otherwise require a current valid receipt; do not load Initialization.

## Commands

- **Initialization**: apply Receipt gate before feature work.
- **Routine**: validate the receipt, then apply Partition router.
- **Discovery**: use FlutterDesign MCP `flutter_design.components` or CLI `dart run flutter_design:flutter_design_components NAME...` before component selection or integration. Batch Chinese/English names in one call. Results include usage, requirements, public imports, sources and platform contracts. MCP initialize and component discovery return this basic skill text. Component-specific requirements belong only to query data, never this root or its partitions.
- **Localization**: regenerate `references/SKILL.zh-CN.md` from this final root as a non-canonical mirror; never route to or embed it.

## Rule Properties

Rules are **initialization-only**, **ongoing**, or **conditional/migration**, each with **Priority**, **Scope**, **Conditions**, **Action**, and **Evidence**.

## Rules

### Receipt gate

**Priority**: Critical

**Scope**: Initialization, receipt validity, reinitialization.

**Conditions**: Any Initialization trigger above.

**Action**: Run `references/initialization.md` and Verification. A receipt is valid only with `schemaVersion: 1`, `skillMarker: flutter-app-design@init-1`, `state: complete`, all requested platforms, non-empty `completedChecks`, and `projectIdentityMaterialized: true`; Android also needs `androidReleaseSigningMaterialized: true`. Initialization alone owns receipt creation/migration, signing, identity, and one-time contracts. Write/refresh only after all checks pass; otherwise stop and leave it unchanged. Baseline receipts are invalid for created projects.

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
| Motion integration policy | `references/motion-recipes.md` |
| Page/sidebar/content/master-detail transitions | `references/motion-navigation.md` |
| Motion review, audit, vocabulary, validation | `references/motion-review.md` |
| Android/mobile, edge-to-edge, delivery, high refresh | `references/mobile.md` |
| Windows shell/title bar, native input, desktop interaction | `references/desktop.md` |
| Flutter Web startup, localhost cold start, bootstrap, JS/Wasm payload | `references/web-performance.md` |
| Basic problem solving: Acrylic/Mica, DPI, desktop text, Material hierarchy, top bar, standard-template propagation | `references/basic-troubleshooting.md` |

Single-domain work loads this root, the receipt, and one smallest partition; cross-domain work loads only the smallest necessary set. Valid-current routine work does not reload Initialization for setup-provisioned items.

**Evidence**: Record receipt status and loaded partitions; justify each cross-domain partition or Initialization load.

### Specialist boundary

**Priority**: High

**Scope**: Responsibilities shared with specialist skills.

**Conditions**: Work includes workflow/evidence, server, API, Web, deployment, or concerns beyond Flutter client UI semantics.

**Action**: This skill owns Flutter UI; CodexMax owns workflow/evidence; `server-design` owns server/API/Web/deployment. Consult them without copying rules.

**Evidence**: Identify the Flutter partition, external owner, and applied boundary.

## Workflow

1. Classify Initialization vs routine; inspect receipt/platforms.
2. If triggered, complete Receipt gate; stop on Verification failure.
3. If valid-current, route without Initialization.
4. Preserve shared primitives and one Widget Tree/state/model/callback set across adaptive presentations.
5. Run routed/project Verification; if invalidated, return to step 2.
6. Record receipt status, partitions, results, and routing/reinitialization reasons.

## Validation

- **Structure**: valid frontmatter; required section order; exactly three five-property rules; English UTF-8 root; size <= 6144 bytes.
- **Routes**: exactly 13 resolvable canonical destinations; no source/upstream attribution partition, deprecated route, old `motion.md`, or copied domain rules.
- **Receipt**: cover current, missing/malformed/stale, platform addition, migration, Android conditional signing, failed Verification, and baseline reuse.
- **Loading**: one domain = root + receipt + one smallest partition; cross-domain = smallest set; triggered Initialization is complete; routine never reloads it.
- **Localization**: `references/SKILL.zh-CN.md` mirrors this final root, is non-canonical, and is not a route.
- **Boundary**: Flutter UI, workflow/evidence, and server-side concerns stay with their canonical owners.

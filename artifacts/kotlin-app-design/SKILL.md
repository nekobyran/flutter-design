---
name: kotlin-app-design
description: >-
  Use when creating or changing native Android/Kotlin applications, Jetpack Compose
  or Material 3 UI, Android Views and custom drawing, navigation, state, data,
  background work, motion, performance, build, signing, or release behavior. Enforces
  mandatory Complete Initialization with a verified project receipt and minimal
  reference loading for routine work.
---

# Kotlin App Design

This canonical root is an English-only router. Keep detailed implementation rules and numeric values in the reference partitions. Routine iterations read only this root, the project initialization receipt, and the smallest reference set required by the task.

## Trigger Conditions

Use this skill for native Android/Kotlin work including Jetpack Compose, Material 3, Android Views, custom `View`/`Drawable` drawing, adaptive UI, ViewModel/state flows, Navigation Compose, Room/DataStore, WorkManager, networking/repositories, Android performance, Kotlin/Gradle configuration, and Android release delivery.

Complete Initialization is mandatory before feature work for a new Android/Kotlin project, first adoption of this skill by an existing project, a missing, invalid, or stale receipt, a requested namespace or application-identity change, a platform, toolchain, UI-baseline, build-baseline, edge-to-edge, or release-signing migration, or any other initialization-owned migration.

For routine iteration with a valid current receipt, do not reread Initialization. Load only this root, `.kotlin-app-design-init.json`, and the smallest matching reference partition set.

## Commands

- Complete Initialization path: load `references/initialization.md` completely and execute its entire checklist before feature work.
- Routine path: validate `.kotlin-app-design-init.json` against the real project without loading Initialization, then load only the required reference partition or partitions.
- Reusable custom Kotlin controls: select only task-required files from `assets/widgets/`; replace their example package before use and retain only dependencies required by the selected controls.
- Validate this skill with `scripts/verify_skill.ps1`.
- `references/SKILL.zh-CN.md` is a non-canonical Chinese reading aid. The English root and English reference files remain authoritative.

## Rule Properties

Rules are classified as:

- **initialization-only**: setup that occurs once per project identity and is canonically owned only by `references/initialization.md`;
- **ongoing**: behavior that remains applicable during every relevant implementation task and is owned only by its domain reference;
- **conditional/migration**: a documented invalidation condition that requires Complete Initialization to run again, while the one-time implementation body remains owned by Initialization.

Do not duplicate one-time setup bodies in domain partitions or inline full domain rules in this root. Each rule uses Priority, Scope, Conditions, Action, and Evidence semantics even when a reference groups related rules compactly.

## Rules

### Complete Initialization and receipt validity

**Priority**: Critical

**Scope**: Project bootstrap, first skill adoption, and initialization-owned migrations.

**Conditions**: New project, first adoption of this skill, missing, malformed, incomplete, invalid, or stale receipt, application identity change, requested Android platform baseline migration, toolchain or UI-baseline migration, edge-to-edge baseline migration, build-baseline migration, or release-signing materialization or migration.

**Action**: Treat Complete Initialization as a blocking gate before feature work. Load and execute `references/initialization.md` completely. Initialization exclusively owns all one-time rules for project identity, namespace and application id, toolchain, Compose and Material 3 baseline, edge-to-edge baseline, release-signing continuity, build baseline, and verification receipt. The project receipt is `.kotlin-app-design-init.json`. A valid receipt requires `schema=1`, `skillMarker=kotlin-app-design@init-1`, `state=complete`, non-empty project identity, materialized Android namespace and application id, recorded toolchain, UI, edge-to-edge, signing-continuity, and build baselines, and non-empty verified checks. Write or refresh the receipt only after successful initialization verification. Do not record credentials, key material, passwords, or tokens in the receipt.

**Evidence**: The receipt exists, parses successfully, matches the materialized project and current initialization-owned baselines, and records checks produced after successful verification rather than copied from a template or another application.

### Partition router

**Priority**: Critical

**Scope**: All Kotlin/Android tasks after initialization classification.

**Conditions**: Every task.

**Action**: Route to the smallest applicable set:

| Task need | Load |
| --- | --- |
| New project, bootstrap, identity or signing migration, initialization-owned baseline migration, or missing, invalid, or stale receipt | `references/initialization.md` |
| Architecture, ViewModel, state/event ownership, coroutines, lifecycle | `references/architecture-state.md` |
| Compose, Material 3, theme, insets, accessibility, Android Views/custom drawing | `references/compose-material3.md` |
| Navigation, typed routes, lists, paging, stable keys, adaptive/master-detail UI | `references/navigation-lists.md` |
| Repository/data boundary, network parsing, Room/DataStore, WorkManager, SAF/files | `references/data-background.md` |
| Motion decisions, gestures, reduced motion, recomposition/render performance, high refresh | `references/motion-performance.md` |
| Ongoing Gradle/Kotlin build behavior, lint/tests, release operations, shrinking, ABI, artifacts, and verification | `references/release-build.md` |

The normal single-domain path is root + receipt + one reference. Load multiple references only when the task materially crosses boundaries. Never load Initialization merely because a component was originally provisioned there. Domain references contain ongoing rules and invalidation triggers only; they must not duplicate initialization-owned setup bodies.

**Evidence**: Task notes identify receipt status, every loaded reference, and a concrete cross-domain reason for each additional partition. Routine notes confirm that Initialization was not loaded when no invalidation condition applied.

### Prefer platform primitives

**Priority**: High

**Scope**: Compose UI, Android Views, graphics, and reusable widgets.

**Conditions**: A Material 3, Compose Foundation, AndroidX, or Android platform primitive provides equivalent geometry, visuals, interaction semantics, accessibility, or behavior.

**Action**: Use the existing primitive. Custom drawing is forbidden when an equivalent Material 3, Compose Foundation, AndroidX, or platform control exists. Do not recreate buttons, switches, sliders, menus, dialogs, navigation bars, text fields, progress indicators, or standard surfaces with Canvas, custom `View`, or custom `Drawable` code for visual novelty. Reserve custom drawing for genuinely missing geometry, visualization, or interaction semantics.

**Evidence**: Every custom-drawn implementation states the unmet requirement and why available platform primitives cannot satisfy it cleanly. Accessibility and interaction evidence accompanies any permitted custom control.

For hierarchical action menus, keep the submenu surface flush with the parent menu edge by default. Only flip or inset the submenu when the popup would violate the viewport safe edge. Parent and submenu surfaces keep the same corner radius; placement must not visually square off the parent's right corners.

For contextual large-screen sidebars, use the shared video-calibrated geometry when that interaction is requested: sidebar width is 28% of the available viewport clamped to 248-428dp, the sidebar moves 0.5W while content moves 1.0W, open is about 192ms and close about 160ms, and title/back controls stay outside the moving layers. Do not apply this as a top-level navigation rule.

### Reusable widget assets

**Priority**: High

**Scope**: Reusable custom Kotlin controls under `assets/widgets/`.

**Conditions**: A task requires behavior supplied by an existing widget asset and no equivalent Material 3, Compose Foundation, AndroidX, or platform primitive is suitable.

**Action**: Treat `assets/widgets/` as a selective source of reusable custom Kotlin controls, not as a package to import wholesale. Reuse only task-required files, replace example package declarations, preserve documented contracts, and adapt integration without duplicating parallel controls. The presence of an asset does not override the platform-primitive rule.

**Evidence**: Implementation notes identify each selected asset, its reuse reason, package adaptation, required dependencies, and the verification performed in the target project.

### Specialist ownership

**Priority**: High

**Scope**: Work shared with other project skills.

**Conditions**: Task workflow/evidence, server/API/Web/deployment, Flutter, or another specialist surface is involved.

**Action**: Kotlin/Android client semantics live here. CodexMax owns task/workflow/evidence mechanics. Server/API/Web/deployment rules remain with their specialist owner. Flutter UI remains with the Flutter design skill. Reference other owners; do not copy their rule bodies here.

**Evidence**: Implementation notes keep ownership boundaries explicit and identify any specialist rule source used for a cross-surface task.

## Workflow

1. Classify the request as a Complete Initialization trigger or routine iteration.
2. For an existing project, inspect and validate `.kotlin-app-design-init.json` against the materialized project and current initialization-owned baselines.
3. If Complete Initialization is required, stop feature work, load `references/initialization.md` completely, execute its full checklist, and complete all required verification before writing or refreshing the receipt.
4. If initialization verification fails, do not mark the receipt complete and do not continue routine feature work; retain failure evidence and resolve the initialization failure first.
5. For routine work, load only this root, the valid current receipt, and the smallest routed reference set. Do not load Initialization unless an invalidation condition is true.
6. Inspect existing architecture, project conventions, platform primitives, and shared controls before adding parallel abstractions or selecting files from `assets/widgets/`.
7. Make the smallest complete implementation that preserves lifecycle, state ownership, accessibility, performance, build, and release constraints owned by the loaded references.
8. Run the validation required by each loaded reference plus applicable project build and test checks. Record receipt status, loaded references, checks, outcomes, and any permitted custom-control rationale.
9. If an initialization invalidation condition appears during routine work, stop, discard the routine classification, and execute Complete Initialization before continuing.

## Validation

- Frontmatter contains non-empty `name` and trigger-style `description` beginning with `Use when`.
- Canonical root contains no CJK characters.
- Required sections remain in this order: Trigger Conditions, Commands, Rule Properties, Rules, Workflow, Validation.
- Required routed references exist exactly as `references/initialization.md`, `references/architecture-state.md`, `references/compose-material3.md`, `references/navigation-lists.md`, `references/data-background.md`, `references/motion-performance.md`, and `references/release-build.md`.
- `references/SKILL.zh-CN.md` remains a non-canonical reading aid.
- Reusable asset directory contains `README.md`, `AdaptiveSplitHandle.kt`, `WindowPreviewView.kt`, `DefaultAppIconDrawable.kt`, `DesktopWallpaperDrawable.kt`, `AppFilePicker.kt`, and `AppOpenWithPicker.kt` under `assets/widgets/`.
- One-time project identity, namespace/application identity, toolchain, Compose/Material 3 baseline, edge-to-edge, release-signing continuity, build baseline, and receipt rules are owned only by Initialization.
- Domain references contain ongoing rules and initialization invalidation triggers without duplicating initialization bodies.
- Receipt validation preserves `schema=1`, `skillMarker=kotlin-app-design@init-1`, `state=complete`, project identity, materialized namespace/application id, toolchain/UI/edge-to-edge/build baselines, release-signing continuity state, and non-empty verified checks.
- A missing, invalid, stale, mismatched, or unverifiable receipt fails closed: feature work remains blocked until Complete Initialization succeeds.
- Routine valid-receipt work never rereads Initialization unless an invalidation condition becomes true.
- The normal routine load is this root, the receipt, and one domain reference; every additional partition has recorded cross-domain justification.
- UI defaults to Material 3, Compose Foundation, AndroidX, or platform primitives. Custom Canvas, `View`, and `Drawable` code remains narrowly scoped and is absent when an equivalent primitive exists.
- Files selected from `assets/widgets/` are task-required reusable controls, use the target package, and do not introduce unrelated widget assets or dependencies.
- Kotlin source assets compile in a minimal Android/Compose fixture using the configured D/H drive toolchain.
- Required checks record command or check identity, outcome, and relevant failure evidence; failed required checks are not represented as successful verification.
- No credentials, release key material, passwords, tokens, `local.properties`, or machine-specific secrets are packaged in the skill or initialization receipt.

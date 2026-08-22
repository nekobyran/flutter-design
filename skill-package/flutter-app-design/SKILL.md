---
name: flutter-app-design
description: "Use when designing or changing Flutter or Material 3 UI, adaptive layout, controls, navigation, motion, Windows or Android behavior, or Flutter-Rust client ownership; enforces complete project initialization and receipt-driven minimal domain loading for later iterations."
---

# Flutter App Design

This canonical root is an English-only index and router. Keep domain and numeric rule bodies in their reference files. Routine work reads only this root, the project receipt, and the smallest relevant partition set.

## Trigger Conditions

Use this skill for Flutter or Material 3 UI, theme and color, controls, navigation, pages and layout, animation, Windows desktop shell behavior, Android or mobile behavior, adaptive desktop/mobile work, and Flutter-Rust client ownership.

Complete Initialization is mandatory for first project creation or bootstrap, a missing, invalid, or stale receipt, requested platform addition, or an initialization-owned migration.

For routine iteration with a valid and current receipt, do not reread Initialization. Load only this root, the receipt, and the smallest domain partition set that covers the task.

## Commands

- Initialization path: load `references/initialization.md` completely and execute its complete checklist before feature work.
- Routine path: validate `.flutter-app-design-init.json`; when valid and current, load only the relevant domain partition or smallest necessary partition set.
- Preferred blank baseline: `templates/initialized_blank_flutter/` or `templates/initialized_blank_flutter.zip`. A reusable template baseline is not itself a valid project receipt.
- Standard new-page sample: `assets/samples/standard_adaptive_page.dart`.
- Reusable widgets: select only feature-required items from `assets/widgets/`.
- Localization: regenerate `references/SKILL.zh-CN.md` from this final English root as a separate, non-canonical reading aid. Never embed its localized body in this root or combine it with canonical output.

## Rule Properties

Rules are:

- **initialization-only**: one-time executable setup, canonically owned only by `references/initialization.md`;
- **ongoing**: continuously applicable behavior, canonically owned by the matching domain partition;
- **conditional/migration**: complete Initialization rerun only when its documented invalidation condition is true.

Domain partitions may reference Initialization but must not duplicate one-time setup. Cross-partition dependencies reference their canonical owner rather than copying rule bodies. Each rule below declares **Priority**, **Scope**, **Conditions**, **Action**, and **Evidence**.

## Rules

### Initialization validity

**Priority**: Critical

**Scope**: Initialization-only setup and conditional or migration reinitialization.

**Conditions**: First project creation or bootstrap, missing or invalid receipt, stale receipt, requested platform addition, or initialization-owned migration. Using a preinitialized template does not waive these conditions.

**Action**: The project receipt is `.flutter-app-design-init.json`. Validity requires initialization schema `1`, `skillMarker=flutter-app-design@init-1`, `state=complete`, coverage of every requested platform, non-empty verified checks, materialized project identity, and materialized Android release signing when Android is in scope. `references/initialization.md` owns the complete receipt, invalidation, setup, migration, and all one-time executable contracts from every domain.

For every initialization trigger, load and execute that file completely. When using a preferred baseline, verify baseline-provided items, materialize project-unique identity and required signing, complete Verification, and only then write or refresh the real project receipt. The reusable baseline and any receipt shipped with or describing it are not a valid receipt for the created project.

For routine work, validate the existing receipt first. If it is valid and current and no known initialization invalidation condition is true, do not read or rerun Initialization.

**Evidence**: The real receipt records the required schema, marker, complete state, requested platforms, non-empty verified checks, and materialized project identity; when Android is in scope, it also records materialized Android release signing. Initialization or rerun evidence shows that the complete checklist and its Verification passed before the receipt was written or refreshed.

### Partition router

**Priority**: Critical

**Scope**: Ongoing loading and canonical domain ownership.

**Conditions**: Every task after deciding whether Initialization is required.

**Action**: Route without inlining referenced rule bodies:

| Task need | Load |
| --- | --- |
| New project, bootstrap, missing/stale receipt, platform addition, initialization-owned migration | `references/initialization.md` |
| Shared Flutter/Rust ownership, Material 3, `ColorScheme`, Escape layering, base architecture/theme | `references/architecture-theme.md` |
| Controls, menus/dialogs, navigation, selection, category/tab bars, scrollbars, dividers | `references/controls-navigation.md` |
| Settings pages, master-detail, route/layout hierarchy | `references/pages-layout.md` |
| Animation decisions, curves/timings, gestures/springs, page/sidebar transitions, reduced motion, animation review | `references/motion.md` |
| Android/mobile edge-to-edge, Release delivery/signing continuity, high refresh | `references/mobile.md` |
| Windows shell/titlebar ongoing contract, native hit testing, mouse/keyboard, Acrylic, fonts, Escape | `references/desktop.md` |
| Animeko desktop source measurements | `references/animeko-desktop-layout-data.md` |
| Material Files dialog motion measurement | `references/material-files-dialog-motion.md` |

The normal single-domain path is root + receipt + one partition. Load multiple partitions only when the request materially crosses their boundaries, and always choose the smallest set that fully covers the task. Do not load Initialization merely because a component was originally provisioned there; load it only for an initialization trigger.

**Evidence**: Task evidence identifies receipt status and every loaded partition. Any partition beyond the normal one-partition path, or any Initialization load, is justified by a material cross-domain need or initialization trigger.

### Specialist boundary

**Priority**: High

**Scope**: Ownership shared with other skills.

**Conditions**: Work touches workflow or evidence process, server, API, Web, deployment, or responsibilities outside Flutter client UI semantics.

**Action**: Flutter UI rules live here. CodexMax owns task, workflow, and evidence process. `server-design` owns server, API, Web, and deployment rules. Reference those canonical owners without copying their rule bodies into this skill.

**Evidence**: Supporting notes keep Flutter UI requirements in the routed partition and identify external canonical owners for workflow, evidence, server, API, Web, or deployment dependencies.

## Workflow

1. Classify the task as an initialization trigger or routine iteration.
2. If a project exists, inspect `.flutter-app-design-init.json` against this root's receipt identity and known invalidation triggers.
3. For first creation or bootstrap, a missing, invalid, or stale receipt, platform addition, or initialization-owned migration, execute `references/initialization.md` completely before feature work. Complete its Verification before writing or refreshing the real receipt.
4. With a valid and current receipt, do not reread Initialization. Load only this root, the receipt, and the smallest matching partition set from the router.
5. Prefer existing project and shared primitives over parallel abstractions. Preserve one Widget Tree, state, model, and callback set across adaptive presentations.
6. Run relevant domain validation and project Verification.
7. If an initialization invalidation condition arises, stop routine work, return to step 3, and refresh the receipt only after complete Initialization passes.
8. Record receipt validity, loaded partitions, relevant validation, and justification for cross-domain loading or reinitialization.

## Validation

- Frontmatter is valid, with non-empty `name` and `description`; the description uses `Use when ...` trigger semantics.
- This canonical `SKILL.md` contains no CJK characters and remains an English-only compact router rather than a specification monolith.
- Section order remains Frontmatter, Trigger Conditions, Commands, Rule Properties, Rules, Workflow, Validation.
- Every rule under `## Rules` is a `###` entry with bold **Priority**, **Scope**, **Conditions**, **Action**, and **Evidence** properties.
- All one-time executable rules from every domain are canonically owned only by `references/initialization.md`; domain partitions may reference but never duplicate them.
- These routes remain available and unchanged: `references/initialization.md`, `references/architecture-theme.md`, `references/controls-navigation.md`, `references/pages-layout.md`, `references/motion.md`, `references/mobile.md`, `references/desktop.md`, `references/animeko-desktop-layout-data.md`, and `references/material-files-dialog-motion.md`.
- First-project and invalidation flows require complete Initialization, baseline verification, project-unique identity and signing materialization, Verification, and real receipt creation only after success.
- Routine valid/current-receipt flow never rereads Initialization unless an initialization invalidation condition becomes true.
- Receipt validation preserves `.flutter-app-design-init.json`, initialization schema `1`, `skillMarker=flutter-app-design@init-1`, `state=complete`, requested-platform coverage, non-empty verified checks, project identity materialization, and Android release signing materialization when Android is in scope.
- Loading remains root + receipt + one partition for normal single-domain work, expanding only to the smallest materially necessary partition set.
- Domain contracts and numeric values remain in one canonical reference owner and are not inlined here. Domain reference files remain unchanged except for regeneration of `references/SKILL.zh-CN.md`.
- `references/SKILL.zh-CN.md` is regenerated only from the final English root as a separate, dedicated, non-canonical reading aid and preserves the same triggers, receipt behavior, routing table, initialization gate, and loading strategy.
- `templates/initialized_blank_flutter/`, `templates/initialized_blank_flutter.zip`, their manifest/hash, and README pass Initialization's template validation: no secrets; format, analyze, and test; Windows debug build; Android debug build; fail-closed release signing before materialization; and structural source checks. A template baseline is not a valid project receipt.
- `assets/samples/standard_adaptive_page.dart` and `assets/widgets/` remain unchanged, and only feature-required reusable widgets are selected.
- Ownership remains separated: Flutter UI here, task/workflow/evidence in CodexMax, and server/API/Web/deployment in `server-design`.

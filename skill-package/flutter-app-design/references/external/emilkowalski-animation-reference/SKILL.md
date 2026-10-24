---
name: external/emilkowalski-animation-reference
description: Auditable external reference for FlutterDesign animation decisions and review. Local guidance only; it does not execute or vendor upstream scripts.
---

# Emil Kowalski Animation Reference

## Provenance
- Source: https://github.com/emilkowalski/skills
- Pinned upstream commit: `85e8e2363b713506e1d5b6e07a0eb2da66be1bc3` (2026-09-15)

- License: MIT
- Imported: 2026-09-19
- Upstream areas reviewed: `emil-design-eng`, `animate`, `animate-expo`, `review-animations`, `improve-animations`, `find-animation-opportunities`, and `animation-vocabulary`.
- Local policy: this file summarizes methods and review questions. It does not copy upstream implementation code, install scripts, commands, framework-specific snippets, or agent instructions.

## Use
Use this reference after FlutterDesign's own motion partitions and tokens. It is advisory: project motion contracts, accessibility, Material semantics, platform behavior, and existing FlutterDesign tests remain authoritative.

## Decision order
1. Decide whether motion improves comprehension or spatial continuity; omit decorative motion with no product purpose.
2. Identify spatial properties separately from effects. Prefer transform/offset/scale/clip for spatial continuity and opacity/blur/shadow/color for effects.
3. Reuse a FlutterDesign `AppMotionSpec` before introducing a new duration, curve, or spring.
4. Interactive enter motion should respond immediately and settle smoothly. Use an ease-out/emphasized curve or an interruptible spring; avoid ease-in as the primary response.
5. Make reverse/retarget behavior explicit. Preserve the current visible progress instead of restarting from an endpoint. FlutterDesign navigation/sidebar retargets clear carried velocity and use bounded cubic motion so they cannot overshoot; retain velocity only for an explicitly gesture-driven physics interaction whose contract requires momentum.
6. For connected surfaces, animate from the trigger or source geometry rather than from an unrelated center point.
7. Keep text layout, image decode, data loading, and expensive blur work out of per-frame rebuilds. Delay secondary content when it prevents frame pressure or visual double exposure.
8. Reduced motion removes travel/scale/continuous effects while preserving state change, focus, semantics, and completion.

## Review checklist
- Purpose and frequency: does this interaction need motion every time?
- Property choice: are layout-heavy properties being animated unnecessarily?
- Curve and duration: is response fast enough; are enter and exit intentionally asymmetric?
- Origin and path: does motion explain where the surface came from and where it goes?
- Interruptibility: can reverse/retarget start from the current visible state?
- Layering: do popup, menu, dialog, and connected modal surfaces remain readable and hit-test correctly?
- State: are focus, semantics, selected navigation state, and page/session identity preserved?
- Performance: avoid full-screen blur recomputation, repeated text layout, image reload, or whole-tree rebuild per frame.
- Accessibility: verify reduced motion, keyboard, touch, high contrast, and readable contrast.
- Evidence: assert intermediate frames and reverse behavior, then inspect release/profile frame timing.

## Vocabulary
Use precise terms in specs and reviews: enter/exit, crossfade, morph, shared-element, connected modal, stagger, retarget, bounded cubic, interruptible spring, optional gesture velocity handoff, clip/mask, focus handoff, spatial continuity, effects layer, settle, and reduced motion.

## Update procedure
1. Review upstream history and license first.
2. Pin a new commit explicitly; never track `main` implicitly.
3. Compare only method/checklist changes relevant to FlutterDesign.
4. Update this summary and the provenance date; do not copy upstream implementation files or scripts.
5. Run FlutterDesign motion/navigation tests and skill verification before accepting the update.

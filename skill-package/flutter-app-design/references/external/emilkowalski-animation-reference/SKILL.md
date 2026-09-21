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
3. Reuse a FlutterDesign motion token before introducing a new duration, curve, or spring.
4. Interactive enter motion should respond immediately and settle smoothly; avoid ease-in as the primary response.
5. Make reverse/retarget behavior explicit and preserve current progress instead of restarting from an endpoint.
6. For connected surfaces, animate from the trigger or source geometry.
7. Keep expensive layout/decode/blur work out of per-frame rebuilds.
8. Reduced motion removes travel/scale/continuous effects while preserving state change, focus, semantics, and completion.

## Review checklist
- Purpose and frequency.
- Property choice and layout cost.
- Curve, duration, origin, and path.
- Interruptibility and reverse behavior.
- Layering, focus, semantics, and session identity.
- Release/profile performance.
- Reduced motion, keyboard, touch, high contrast, and readable contrast.
- Intermediate-frame and reverse evidence.

## Update procedure
1. Review upstream history and license.
2. Pin a new commit explicitly; never track `main` implicitly.
3. Update only methods/checklists relevant to FlutterDesign.
4. Do not copy upstream implementation files or scripts.
5. Run FlutterDesign motion/navigation tests and skill verification.

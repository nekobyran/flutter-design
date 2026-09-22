# Motion Review and Validation

> Rule class: **ongoing**. Load this partition for animation audit/review, opportunity discovery, terminology, or validation methodology. Pair with the implementation partition only when a change is actually being designed.

## Review checklist
- Review is strict: check purpose/frequency, curve/duration, origin/spatial path, interruptibility, performance, reduced motion/input gating, shared-token consistency, product motion personality, and whether the interaction should have no animation at all. “It runs” is not acceptance evidence.
- Treat these as high-priority defects: visible motion on high-frequency/keyboard actions; UI `ease-in`; unexplained everyday UI above `300ms`; enter from `scale 0`; trigger-anchored surfaces growing from center; non-retargetable keyframes on frequently changing state; broad per-frame layout animation; whole-tree rebuilds; missing reduced motion; touch pseudo-hover; contradictory enter/exit directions; heavy animation on every list item; parallel near-duplicate curves/durations.
- Repair order: remove motion that should not exist → reduce distance/properties → correct curve/timing → correct origin/path → make controller/spring interruptible → reduce rebuild/repaint → add reduced-motion/input gating → polish last.
- New motion opportunities are intentionally scarce: prioritize missing press feedback, abrupt meaningful state changes, unclear spatial origin, or rare success/first-use moments. Do not animate every component to make a page feel “alive”.
- Before changing an existing system, build a motion map of shared curve/duration/spring tokens, controllers/Tweens/implicit animations, route transitions, gesture simulations, reduced-motion branches, and high-frequency entry points. Extend the existing token/system instead of creating a parallel one.
- A motion change plan identifies concrete file/component, current defect, target timing/curve/spring, existing token to reuse, implementation steps, boundaries that must not change, mechanical tests, and feel-check. If source structure has drifted, inspect it rather than guessing.

## Terminology
- Use standard names consistently: Fade, Slide, Scale, Pop, Reveal, Enter/Exit; Keyframes, Tween/Interpolation, Stagger, Orchestration, Delay; Crossfade, Morph, Shared-element transition, Layout animation, Origin-aware animation; Scroll reveal, Scroll-driven, Parallax, Page/View/shared transition; Hover, Press/Tap, Hold-to-confirm, Drag/Reorder, Swipe-to-dismiss, Rubber-banding, Ripple.
- Curve vocabulary: ease-out = fast response/slow settle; ease-in-out = slow ends/faster middle for visible A→B movement; ease = light general state transition; linear = true constant progress. Normal interactive UI does not use ease-in as its primary response curve.
- Physics vocabulary: Spring, Damping, Bounce/Overshoot, Momentum, Velocity, Perceptual duration, Interruptible animation. Continuous attention effects such as Marquee/Loop/Yoyo/Orbit/Pulse/Float/Idle are off by default for productivity UI and always obey reduced motion.
- Visual handoff vocabulary: Blur, Clip, Mask, before/after slider, line drawing, text morph, Skeleton/Shimmer, Number ticker. Numeric animation uses tabular/monospaced digits where width changes would otherwise jitter layout.

## Shared implementation reference
- Reusable Flutter motion tokens/controller/fixed-step primitives live in `../assets/motion/app_motion.dart`. Extend that shared system instead of introducing parallel per-component curves or spring owners.

## External audit reference
- For a second-pass animation review, consult `external/emilkowalski-animation-reference/SKILL.md` after FlutterDesign's own motion rules. The external reference is advisory, pinned, licensed, and must not override local tokens, accessibility, platform, or release contracts.

## Validation
- New route, spring, drag, or complex crossfade gets a `2–5×` slow-motion/test-timeline feel-check for abrupt start/end, origin, opacity/transform synchronization, blank gaps, and double exposure.
- Critical animations assert at least 1–2 intermediate frames, not just the final state. Verify relevant opacity/offset/scale/rect relationships; pop/reverse gets its own test instead of assuming `reverse()` is correct.
- Gesture behavior is validated on real touch hardware; high-refresh behavior covers 60Hz plus at least one 90/120Hz-class mode when available.
- Judge performance in profile/release and use Flutter performance overlay/DevTools frame charts for UI/Raster spikes. Release smoothness does not excuse structurally expensive per-frame layout/rebuild work.
- Before release, review again at normal speed with reduced motion, mouse, touch, and reverse/back navigation. Repeated viewing during implementation can hide timing errors, so final acceptance must include a fresh normal-speed pass.

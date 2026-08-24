# Motion Core

> Rule class: **ongoing**. Load this partition for motion decisions, implementation strategy, curves/timing, performance, or reduced-motion behavior. Initialization owns only baseline transition plumbing.

## Decision model
- Decide **whether to animate before how to animate**: frequency → purpose → implementation → animated properties → curve/duration or spring → interrupt/exit → reduced motion/input → feel-check. Roughly 100+ uses/day or high-frequency keyboard actions default to immediate state changes; frequent hover/navigation/toggles get only near-imperceptible feedback; ordinary Dialog/Drawer/Toast/detail transitions may use standard motion; strong delight is reserved for rare success/onboarding moments.
- Every animation needs a named purpose: feedback, spatial continuity, state indication, preventing a jarring change, low-frequency explanation, or rare delight. “Looks cooler” is not sufficient. Reading/comparison/productivity surfaces stay stable; do not keep important data moving for decoration.
- Prefer an existing project motion token or validated transition. New duration/curve/spring values must extend the shared system rather than create a parallel near-duplicate. When feel cannot be established from code, require slow-motion/frame or device review rather than inventing values.
- Recording-based calibration, when available, follows stable geometric anchors: track at least 1–2 repeatable text/icon/edge anchors across frames and compare x/y/scale/opacity across repeated transitions. Geometry evidence overrides a subjective single-frame impression.

## Flutter implementation and performance
- Use the lowest-cost implementation that meets behavior: implicit animations/controllers and `FadeTransition`/`ScaleTransition`/`SlideTransition` for simple states; redirectable controllers or spring simulations for interruptible, gesture-driven, velocity-carrying motion. Do not add a motion dependency for a basic fade/scale.
- Hot paths prefer transform/opacity/clip. Avoid continuously animating `width/height/padding/margin/top/left` because they trigger layout; semantic collapse/accordion is an allowed short, localized exception. Never apply “transition all” behavior through `AnimatedContainer`; enumerate the properties that should change.
- Enter/exit must not originate from `scale 0`. Small surfaces normally use about `.95–.97 + opacity`; press may use `.95–.98`, default `.97`. Triggered surfaces derive transform origin from the trigger/anchor; centered modal/dialog surfaces may use center origin.
- Translate relative to the component, viewport, or real pane rect instead of hard-coded screenshot pixels. Existing pane/constraint geometry is authoritative for master-detail and route morphs. Keep gesture updates local; use `RepaintBoundary` only when profiling justifies it. Never perform avoidable IO, large layout work, or whole-tree `setState` every animation frame.

## Curves and timing
- Enter/exit defaults to strong `ease-out`; movement/morph of an already visible object defaults to `ease-in-out`; hover/color uses short `ease` or `ease-out`; true progress/marquee/hold progress uses `linear`. `ease-in` is not a normal UI primary curve because it delays the response users are watching.
- Shared curve baselines: ease-out `Cubic(0.23, 1, 0.32, 1)`, ease-in-out `Cubic(0.77, 0, 0.175, 1)`, drawer/sheet may use `Cubic(0.32, 0.72, 0, 1)` unless the project already has a more precise token.
- Timing budget: press `100–160ms`; Tooltip/small Popover `125–200ms`; Dropdown/Select/Menu `150–250ms`; ordinary modal/local page transition `200–300ms`; Drawer/large Sheet may be `200–500ms` for distance/gesture reasons. Everyday UI above `300ms` needs explicit justification. Hold-to-confirm may use about `2s linear`, while cancel/release returns in about `200ms ease-out`.
- Professional/productivity UI stays crisp, short, and low-bounce. A component must not suddenly use a different motion personality without semantic reason.

## Accessibility and input
- Reduced motion ships with every animation: remove large translation, spring, parallax, overshoot, and long-distance scale/scroll movement; retain short opacity/color/focus/state feedback when useful. Large page transitions may collapse to a short crossfade or immediate final state.
- Hover motion runs only for an actual hover-capable precise pointer, not merely because the viewport is wide. Touch input must not create pseudo-hover motion.
- Avoid continuous full-screen motion, slow infinite oscillation, or frequent large luminance shifts on functional UI. Sound/haptic/visual feedback, when combined, belongs to the same causal success/error/commit/snap event; the UI meaning must survive if any one channel is unavailable.

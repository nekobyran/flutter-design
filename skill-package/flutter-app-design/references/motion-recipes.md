# Motion Recipes

> Rule class: **ongoing**. Load this partition when implementing or reviewing a concrete component recipe. `motion-core.md` owns general decisions/curves; `motion-gesture.md` owns direct-manipulation physics.

## Component recipes
- **Button/Press:** pointer-down feedback, normally `scale .97`, about `100–160ms`, no decorative bounce; icon and label transform as one object.
- **Menu/Popover/Select:** trigger-origin `scale .95–.97 + fade`, about `150–250ms`; close keeps visible fade-out frames; rapid reopen/close retargets from the current value. `AppAdaptiveActionMenu` remains the menu implementation contract.
- **Tooltip:** about `125–200ms` light scale/fade. An initial anti-accidental hover delay is allowed, but once one tooltip in a nearby group is visible, moving to adjacent items should shorten or remove repeated delay/animation.
- **Generic Dialog/Modal:** center `scale ~.96 + fade` with synchronized backdrop, normally about `200–300ms`; Esc/back exits through the shared route/escape path. A larger modal needs a reason to exceed the ordinary timing budget.
- **App Material Dialog exact transition:** `AppMaterialDialogRoute` / `showAppMaterialDialog` uses enter `400ms`, `Cubic(0.1, 0.7, 0.1, 1)`, opacity `0→1`, center-pivot scale `.8→1`; exit `150ms`, `Cubic(0.3, 0, 0.8, 0.2)`, opacity `1→0`, no scale transform. This exact contract overrides the generic Dialog timing for that shared component. Reduced motion sets both durations to zero and returns the final child without transition wrappers.
- **Drawer/Sheet:** enter/exit along their own full width/height. Preset motion may use the shared drawer curve; direct manipulation is governed by `motion-gesture.md`.
- **Toast:** enter/exit follows one spatial direction with coordinated opacity/translation. Toast stacks and cancellation require interruptible/retargetable state; do not replay every toast from the initial keyframe.
- **Accordion/Collapse:** one of the few allowed height animations. Animate only the required content extent/clip and opacity, about `200ms`, preferably from a measured target extent; do not keep a subtree in long-running layout animation.
- **Stagger:** only for a small number of low-frequency first-screen emphasis items, about `30–80ms/item`; never block interaction and never replay on a high-frequency list during normal scrolling.
- **Hold-to-confirm:** hold progress about `2s linear`; cancel/release about `200ms ease-out`; progress represents real state/safety semantics and may use clip/reveal with light press feedback.
- **Tab/Segment indicator:** move one indicator/clip from its current rect with short `ease-in-out`; do not flash back to an initial rect or simultaneously interpolate excessive unrelated text/background properties.
- **Scroll reveal:** only marketing/demo/specification or genuinely low-frequency emphasized content. Functional lists do not reveal each item for decoration. When the existing showcase pattern is required, first visibility may use opacity `0→1`, `Y 40→0`, `800ms ease-out`, max 4 items, `150ms` stagger, once only. The `800ms` showcase exception must not leak into normal UI timing.
- **Scroll scale reveal:** similarly limited to low-frequency media/single emphasis; opacity `0→1`, scale `.95→1`, `800ms ease-out`; do not combine it with the 40dp Y reveal on the same item.
- **Crossfade:** first fix timing/opacity when two states ghost. A very light blur is allowed only if needed for a short handoff and performance is acceptable; heavy blur is not a generic repair technique.

## Recipe validation
- Rapidly repeat open/close/toggle recipes to verify retargeting and exit frames rather than only final state.
- Apply reduced-motion behavior from `motion-core.md`; component-specific exact contracts above remain the canonical final geometry/state even when their animated path is removed.

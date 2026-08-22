# Motion and Performance

Ongoing rules for Android/Compose animation, gestures, rendering, recomposition, high-refresh behavior, and reduced motion.

## Motion decision order

Before adding animation, decide in this order:

1. frequency: high-frequency actions should be immediate or nearly immediate;
2. purpose: feedback, spatial continuity, state indication, preventing a jarring change, explanation, or rare delight;
3. implementation cost: use the lowest-cost primitive that satisfies the purpose;
4. properties and geometry;
5. curve/duration or spring;
6. interruption/reversal;
7. reduced-motion and input-device behavior;
8. runtime feel/performance verification.

If the only reason is “looks cooler” and the user will see it constantly, omit it.

## Compose animation

- Prefer `animate*AsState`, `AnimatedVisibility`, `AnimatedContent`, transition APIs, or Animatable for local state transitions rather than building a custom frame loop.
- Animate transform/alpha/clip/draw properties when they express the same semantics; avoid repeatedly forcing large layout/recomposition work just for decoration.
- Do not animate every list item on every appearance/scroll. Low-frequency onboarding/showcase entry motion is different from a production scrolling list.
- Trigger-anchored popovers/menus should visually originate from the trigger relationship. Centered dialogs may use subtle center scale/fade.
- Do not make normal surfaces grow from scale zero. Small scale + alpha is sufficient when scale is semantically useful.
- Daily UI motion should usually settle quickly; long >300ms interactions require a concrete spatial/gesture reason.
- UI entrance/exit normally favors ease-out-like response; movement between visible states favors balanced ease-in-out-like timing. Avoid slow ease-in starts after a direct user action.

## Gestures and physics

- Direct manipulation follows the pointer/finger 1:1 after gesture intent is recognized; do not make a drag wait for a canned animation.
- Preserve the initial grab offset when dragging an object.
- Release decisions may use both position and velocity when momentum is meaningful.
- Retarget/reverse an in-flight animation from its current value rather than restarting from the original keyframe.
- Springs should default to well-damped behavior; visible overshoot belongs to interactions whose input carries momentum or where product character explicitly calls for it.
- Over-drag/rubber-band behavior should add increasing resistance, then spring back; do not create a discontinuous hard jump.
- Custom gesture components must coexist correctly with nested scroll, system Back gestures, accessibility actions, and alternate keyboard/D-pad control when applicable.

## Reduced motion

- Respect the platform/user motion-reduction signal available to the application design and avoid large parallax, long translation, repeated scale, or bouncing when reduced motion is requested.
- Reduced motion does not require removing all feedback. Keep short color/alpha/focus/state changes when they improve comprehension.
- Continuous decorative motion must stop or become static under reduced motion.

## Recomposition performance

- Do not optimize by folklore. Measure with Compose Layout Inspector, compiler metrics, Macrobenchmark, Perfetto, system tracing, or profiler evidence when performance is material.
- Keep hot composable parameters stable/immutable when practical.
- Avoid reading rapidly changing state at a higher level than necessary; move reads closer to the render/interaction node that needs them.
- Do not perform IO, parsing, database work, blocking calls, or large collection transformations in composition.
- Memoize expensive stable objects with `remember`; calculate state-derived values with appropriate memoization/flow transforms when they otherwise repeat excessively.
- Large lists use Lazy layouts and stable keys; avoid nesting unbounded same-direction scroll containers.
- Images must be requested/decoded close to the displayed size when possible; avoid holding full-resolution bitmaps unnecessarily.

## Draw/render performance

- Classic View/Drawable `onDraw` and Compose draw lambdas must avoid per-frame object churn when geometry/paint can be cached.
- Recompute shaders/paths when size/theme/state changes, not on every pixel draw unless unavoidable.
- Do not call `invalidate()` continuously without a changing visual state.
- Shadows, blur, clipping, saveLayer, complex paths, and overdraw can be expensive; use them deliberately and profile high-area/animated cases.
- `RepaintBoundary`/graphics layers are not universal fixes. Add isolation only where profiling or known rendering behavior justifies it.

## High refresh rate

- Do not force the Activity/surface to 60Hz when hardware supports 90/120Hz and the app benefits from it.
- Use Android-supported frame-rate/display mode APIs appropriate to the current API level and content, and update preference when display/window state changes.
- Actual animation timing must be vsync/time based, never frame-count based.
- Power-saving/thermal/platform policy may lower refresh rate; app behavior must remain correct.
- Validate at 60Hz and at least one high-refresh mode for motion-sensitive products.

## Startup and background efficiency

- Keep `Application.onCreate` and first Activity startup lean. Defer non-critical initialization.
- Avoid synchronous disk/network work on the main thread.
- Lazy-initialize expensive libraries that are not required for first frame.
- Background polling must have a real product need and lifecycle/power policy; prefer push/event/durable scheduled work when appropriate.

## Validation

- For complex transition/gesture work, inspect intermediate frames and reverse/interruption behavior, not only final state.
- Test reduced-motion mode.
- Profile release/profile builds for frame time; debug jank alone is not a release conclusion.
- Use Macrobenchmark/Perfetto for startup/scroll/jank claims that affect delivery decisions.
- Verify no frame-count-based physics and no unexpected 60Hz pinning.

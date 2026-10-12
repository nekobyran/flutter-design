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

## FlutterDesign-equivalent non-desktop motion tokens

- Scope rule: independent-page motion is reserved **only for a real independent destination/back-stack layer**. If the user enters another page that owns its own Back/Pop step, use the independent-page transition below. Same-page replacements such as NavigationRail/NavigationBar destination content, tabs, categories, settings sections, wide master-detail detail replacement, and other content slots whose surrounding shell stays mounted must use the shared `AppContentPageSwitcher`, or replace immediately under reduced motion. Never reuse the 0.16W shared-axis travel merely because content changed.
- Independent-page push is 260ms with horizontal travel 0.16W. Incoming content travels +0.16W -> 0 using Flutter `easeInOutCubicEmphasized` (`ThreePointCubic` points `(0.05,0)`, `(0.133333,0.06)`, midpoint `(0.166666,0.4)`, then `(0.208333,0.82)`, `(0.25,1)`), while incoming opacity starts immediately and completes at 85% with `easeOutCubic`. The outgoing page travels 0 -> -0.16W on the same emphasized curve and completes its fade at 58%.

- Independent-page pop is deliberately asymmetric and lasts 300ms. Foreground detail travels 0 -> +0.16W during the first 22% and fades during the first 26% with `easeOutSine`; the underlying page travels -0.16W -> 0 across the full transition with `easeInCubic`, and its opacity recovery starts at 15% and finishes at 100%. Keep an opaque theme-matched route surface underneath so no frame exposes black/transparent navigator background. Text-heavy route translation is snapped to the physical pixel grid.
- `AppSidebarLayout` uses one progress value: open 192ms `easeOutCubic`, close 160ms `easeInCubic`; sidebar travel is 0.5 of its own width while page-content travel is 1.0 of that width. The stable header/title/back action never moves. Reduced motion jumps directly to the final geometry.
- `AppSidebarMasterDetailLayout` compact overlay is 180ms `easeOutCubic`; its scrim fades with the same duration. On expanded layouts its explicit sidebar state reuses the 192ms open / 160ms close timing and the same 0.5W sidebar / 1.0W detail travel as `AppSidebarLayout`, while keeping the detail state mounted. Geometry is owned by `navigation-lists.md`.
- `AppSeamlessCard` is a source-geometry container transform rather than a generic dialog: capture the activated card's real window rect and transform it into the actual target rect over about 280ms; the target may be a modal detail surface or another card in the current page. Modal presentation may synchronize scrim/background treatment with the shape transform, while card-to-card presentation omits modal scrim and keeps the background interaction unblocked. Keep source content laid out at the source extent and target content at the final target extent for the whole morph so text is never scaled or repeatedly reflowed; hand off with alpha and at most a small target-content translation. Reverse into the same source over about 240ms. Reduced motion removes the large geometry transform while preserving the same final target presentation.
- `AppDynamicIslandMessage` morphs from 120x27dp compact geometry to 330x82dp notification geometry. Width, height, and corner radius share a redirectable spring with stiffness 0.10, damping 0.68, reverse momentum retention 0.35, and a target-distance velocity cap of 0.20; this preserves continuity when a new message arrives while collapse is still moving. Message content is always laid out at the final 330x82dp extent, enters over 220ms with ease-out cubic opacity plus a 7dp upward settle, and exits with a 280ms fade. Never scale glyphs with the morphing container. Reduced motion snaps the geometry and removes translation while preserving immediate readable content.
- `AppToast` has three families and uses the SnackBar palette: `inverseSurface` surface, `onInverseSurface` content, and `inversePrimary` progress. Bottom toasts use a monotonic 0.70 -> 1 scale plus alpha over 320ms, keep existing toasts moving upward without replaying their entry animation, and carry a 2dp linear lifetime progress edge; the stack scrolls after three toast heights. Top-right toasts settle from about 1.12 scale while their text rotates about 10 degrees -> 0 and fades in, then fade out on lifetime expiry. Top toasts reveal horizontally from center and reverse that reveal on expiry. All three families support right-swipe removal and open a seamless selectable/copyable detail that pauses and resumes lifetime. All lifetime/cancellation state is interruptible and reduced motion removes large translation/scale.
- `AppContentPageSwitcher` owns the shared short fade plus subtle horizontal settle for same-page replacement. Only replaced page content changes; outer navigation/master/detail shells remain stable. When a width-class change introduces an expanded default/preview detail slot for the first time, that slot may opt into the same shared initial-entry treatment instead of appearing instantly; explicit compact-detail routes keep their geometry transition. Reduced motion replaces or reveals immediately.


- `AppCategoryBar` uses a 220ms tab-selection animation; its 3dp indicator moves with the selected label and the Flutter `Curves.ease` cubic `(0.25, 0.1, 0.25, 1)` rather than independently growing under each label.
- `AppPinnedMultiSelectLayout` reserves a 64dp mobile action bar plus navigation-bar safe inset. Visibility/content-padding transition is 160ms: enter uses `easeOutCubic` fade + Y 0.25 -> 0, exit uses `easeInCubic`; action overflow advances by 72% of the visible action viewport over 220ms `easeOutCubic`.
- `AppMaterialDialog` exact override: enter 400ms, center scale 0.80 -> 1 plus opacity, `Cubic(0.1, 0.7, 0.1, 1)`; exit 150ms, opacity only, `Cubic(0.3, 0, 0.8, 0.2)`. Reduced motion uses zero duration and no transition wrappers. The Flutter package adds a desktop-only top-attached slide and progressively deepening blur barrier; Kotlin Design intentionally keeps this Android/Material contract because desktop shell rules are Flutter-only.
- `AppAdaptiveActionMenu` mirrors the current Flutter Material `MenuAnchor` motion: open timeline 500ms, close 150ms, panel-open fade 50ms, panel-close fade delayed through the first 100ms, and item stagger intervals use relative fade-in duration 1/2, fade-out duration 1/3, fade-out delay 1/3. Menu panel forward height easing is `Cubic(0.3,0,0,1)` and accelerated close uses `Cubic(0.3,0,0.8,0.15)`. Reduced motion mounts/unmounts at the same final geometry without animated travel.
- Action-menu geometry is content-driven: row height 36–48dp, horizontal padding 24–32dp from a 28dp baseline, vertical padding 6–10dp from 8dp, menu radius 12–18dp from 14dp, item radius 10–16dp from 12dp, icon 17–20dp from 18dp, icon gap 16–24dp from 20dp, shortcut gap 12–20dp from 16dp, minimum width up to 176dp, normal maximum 360dp, wide maximum 420dp, and 8dp viewport edge inset. Submenus stay flush with their parent edge, align vertically to the top of the triggering parent row by default, and may overlap by approximately one physical pixel to remove an antialias seam while still flipping at screen edges. Nested Compose `Popup` anchors are local to the parent popup window on Android; convert that local anchor by the parent popup's resolved window origin before positioning the submenu, otherwise the submenu will drift upward/left as in a local-vs-global coordinate bug.
- `AdaptiveSplitHandle` defaults to 1/7 through 6/7 (1:6 through 6:1). Route/lifecycle restoration clears drag, keyboard activation and hover; only real pointer movement or a handled Left/Right/Home/End key reactivates feedback. Pointer release returns to the 4dp idle bar even with retained focus. State-layer geometry changes use 120ms ease-out. Over-drag is `clamp(delta * 0.20, -24dp, 24dp)` and release uses spring mass 1, stiffness 420, damping 30 (normally about 220–280ms). Arrow-key adjustment is 8dp, Shift+arrow is 32dp, Home/End select boundaries, and double activation resets the ratio.
- Shared general baselines remain: ease-out `Cubic(0.23,1,0.32,1)`, ease-in-out `Cubic(0.77,0,0.175,1)`, drawer/sheet `Cubic(0.32,0.72,0,1)`; press 100–160ms with scale about 0.97, tooltip 125–200ms, ordinary menu/popover 150–250ms, ordinary modal/page 200–300ms, hold-to-confirm about 2s linear with about 200ms ease-out release. The exact shared components above override those generic ranges.
- Showcase-only scroll reveal may use 800ms opacity 0 -> 1 and Y 40dp -> 0, at most four items, 150ms stagger, first visibility only. Scale reveal is separately 800ms opacity 0 -> 1 and 0.95 -> 1 and must not be combined with the 40dp translation on the same item.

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

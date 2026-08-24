# Motion Gesture and Physics

> Rule class: **ongoing**. Load this partition for drag/swipe/sheet/direct manipulation, interruptibility, velocity, springs, momentum, rubber-banding, or gesture validation. Pair with `motion-core.md` only when the task also changes general timing/curve policy.

## Direct manipulation
- User-manipulated objects (`Drag`, `Swipe`, sheets, draggable overlays) follow the pointer/finger 1:1 after a small direction hysteresis, preserve the initial grab offset, and continue tracking after the pointer leaves the visual bounds through the gesture arena/pointer ownership. Pointer-down gives immediate feedback; release commits. Track one primary pointer so a second touch cannot steal the object and cause a jump.
- Gesture-driven animation is interruptible. New input takes over from the current visible value; reversal preserves continuous position and velocity. Fast toggle/toast/list states also retarget from the current value instead of restarting a keyframe/Tween from zero.
- Competing gestures should recognize in parallel where possible and cancel losing recognizers once intent becomes clear. Do not insert arbitrary waiting to make drag/swipe feel safer.

## Springs, velocity, and boundaries
- Most UI springs start critically damped or without visible overshoot. Obvious bounce is reserved for motion that actually carries momentum such as flick/throw/drag release. Maintain shared spring tokens; for traditional Flutter `SpringDescription`, tune mass/stiffness/damping on device rather than inventing per-component values.
- A spring has response/settle behavior rather than a trustworthy fixed Tween duration. Pass current velocity into the next simulation so interruption, reversal, and release do not discard momentum.
- Snap/dismiss target selection uses both position and release velocity. A fast flick may cross the intent threshold before the dragged distance crosses the static threshold; calibrate thresholds in logical pixels against component size, device refresh rate, and real interaction instead of copying a screenshot constant.
- Out-of-range motion uses progressive resistance rather than a hard wall. As over-drag grows, additional visual displacement shrinks; release springs back to the legal boundary. Existing split-handle semantics such as `clamp(delta × .20, ...)` express the same rule and should remain continuous.
- Spatial continuity is reversible: an object exits toward its source/destination relationship. A right-side panel exits right; a trigger-origin Popover returns toward its trigger. Forward/reverse easing may differ when the validated timing model requires it, but spatial direction cannot contradict the source geometry.

## Drag-to-dismiss and sheets
- Drag-to-dismiss follows the pointer directly, retains velocity, permits resisted over-drag, chooses dismiss/snap from position + velocity, then settles with a spring initialized from current velocity. It must support reversal and re-grab while settling.
- Drawer/Sheet gestures use the component's own width/height for off-screen geometry. Once the user takes control, switch from preset transition timing to direct drag + spring settle; do not keep a fixed-duration Tween fighting the gesture.

## Validation
- Test new drag/swipe/sheet/spring behavior on real touch hardware for grab offset, reversal, velocity continuity, boundary resistance, re-grab, and settle behavior. Emulator/simulator results are supplementary.
- High-refresh gesture motion must be checked at 60Hz and at least one available 90/120Hz-class mode. Debug jank alone is not release evidence; use profile/release frame data when performance is in question.

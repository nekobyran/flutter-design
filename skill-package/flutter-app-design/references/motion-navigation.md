# Motion Navigation and Layout

> Rule class: **ongoing**. Load this partition for independent-page transitions, shared-axis/fade-through behavior, sidebar motion, content switching, or master-detail orientation transitions.

## Independent pages
- Use independent-page motion **only for a real independent navigation destination / route layer**: the user has entered another page that owns its own Back/Pop step. Ordinary independent pages use `MaterialPageRoute` + shared `AppIndependentPageTransitionsBuilder`; use `AppIndependentPageRoute` only when real geometry such as master-detail morphing requires a custom route. The validated baseline is **horizontal shared-axis + fade-through**, not pure fade.
- Do **not** apply independent-page translation to same-page replacement: top-level NavigationRail/NavigationBar destination content, tabs, categories, settings sections, wide master-detail detail replacement, or another content slot that keeps the surrounding page shell stable. Those replacements use the shared fade-only `AppContentPageSwitcher` (currently 220ms), or replace immediately under reduced motion.

- **Push baseline:** `260ms`; incoming page `+0.16W → 0`, outgoing page `0 → -0.16W`, shared motion `easeInOutCubicEmphasized`. Outgoing opacity completes near the first `58%`; incoming opacity starts on the first frame and reaches full visibility over about `0–85%` with `easeOutCubic`. Maintain real overlap so incoming text is never deliberately delayed and there is no interval where both page contents are effectively absent.
- Horizontal translation must be pixel-aligned to the physical pixel grid. Text-heavy pages retain a suitable repaint boundary; do not use ordinary fractional `SlideTransition` where it causes sub-pixel text shimmer.
- **Pop baseline is not a mechanical reverse:** about `300ms`; foreground detail moves `0 → +0.16W` during roughly the first `22%` and fades over roughly the first `26%` with `easeOutSine`; the underlying page moves `-0.16W → 0` over the full transition with `easeInCubic`, restoring opacity progressively after about `15%`.
- Standard Material routes use real `secondaryAnimation` to drive the outgoing/underlying page. Custom routes provide delegated outgoing motion so only animating the foreground is not acceptable.
- Page content may fade, but the route surface underneath remains theme-matched and `alpha=1`. No push/pop intermediate frame may expose Navigator/window/engine black or transparent background, including the fade gap. Tests assert foreground and background intermediate `opacity + Offset` plus an opaque surface underlay, not only final state.
- Reduced motion removes long shared-axis travel and collapses to a short crossfade or immediate final state.

## Sidebar and content switching
- Sidebar baseline: one controller drives sidebar and content; open about `192ms`, close about `160ms`. Sidebar moves `0.5W` while page content moves `1.0W`, preserving the 2:1 parallax relationship. The stable header/title/back button never moves. Do not replace this with a traditional full-`W` Drawer while content stays fixed, and do not animate sidebar width in a way that causes header layout shift. Reduced motion goes directly to the final layout without parallax.
- A page/panel opened by a high-frequency keyboard command may shorten or remove the complete page transition according to `motion-core.md`; do not force a full fade-through for repeated keyboard navigation.
- Wide master-detail detail switching and NavigationRail/sidebar top-level page switching use the same shared `AppContentPageSwitcher` implementation and parameter set, currently about `220ms AnimatedSwitcher + FadeTransition`. Do not create a second interval/curve/switcher for detail content. Only replaced page content changes; master pane, outer detail surface, navigation, and window chrome remain stable. Reduced motion replaces immediately through the same shared implementation.

## Master-detail orientation changes
- Orientation/breakpoint transitions use the real pane rect and explicit-selection state from `pages-layout.md`. Wide→compact expands from the old detail pane geometry to full-screen only when there is an explicit detail selection; compact→wide restores the underlying master-detail layout, obtains the new detail pane rect, then collapses the current detail route back into that geometry.
- Preserve detail State, `ScrollController`, focus, and unsaved input during the transformation. Do not remount separate wide/compact trees or let breakpoint jitter cause repeated push/pop.

## Local layout motion
- Only independent, clickable, low-frequency cards may use slight hover lift/shadow enhancement, normally `120–200ms` and no more than `4dp`. Lists, menus, buttons, settings rows, and navigation items use state layers instead of hover lift.
- Hover/focus/pressed/expand/select local states normally use `80–200ms`, short `ease`/`ease-out`, and no semantic-free loop, bounce, or artificial delay.

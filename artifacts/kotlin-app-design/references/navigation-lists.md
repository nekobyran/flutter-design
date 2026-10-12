# Navigation, Lists, Paging, and Adaptive Structure

Ongoing rules for Navigation Compose, destination identity, list stability, paging, selection, and large-screen structure.

## Navigation

- Prefer typed/serializable routes in Compose-first applications when supported by the installed Navigation version.
- Route arguments should be stable ids, URIs, primitive parameters, or compact serialized search/filter state. Do not pass large mutable domain objects through navigation.
- Centralize route construction/navigation actions when multiple callers need the same semantics.
- Guard rapid repeated navigation when double taps can enqueue duplicate copies of the same destination.
- Treat system Back as stack navigation/cancellation, not process exit. Dialog/sheet/transient layers should consume Back before underlying destinations when their platform contract requires it.
- Deep links must map to explicit route state and must not bypass authorization/state preconditions merely because they entered through a different path.
- Do not make a ViewModel hold NavController. UI emits intent, navigation layer performs navigation.

## Adaptive navigation

- Compact and expanded navigation presentations may differ (`NavigationBar`, `NavigationRail`, drawer, permanent panel), but destination models, route identity, state, and callbacks remain shared.
- Switching width class must not unnecessarily recreate screen/business state.
- Large-screen master-detail requires separate preview/default selection and explicit user selection when that difference changes compact-mode navigation behavior.
- If the compact form uses independent detail destinations, define how rotation/window resizing maps between single-pane and two-pane states without losing edits or silently navigating to the wrong item.

## Two master-detail page modes

- Treat **standard route master-detail** and **sidebar-context master-detail** as two distinct page-shell patterns. Do not choose between them by visual width alone.
- **Standard route master-detail** is the existing pattern: compact mode can navigate from the master page into an independent detail/subordinate page and expanded mode places those same master/detail destinations side by side. Use it for list -> sub-list, list -> item detail, or another relationship where the detail has real page/Back semantics. Keep preview/default selection separate from explicit selection so rotating or resizing does not silently turn a wide-screen preview into a compact navigation decision.
- **Sidebar-context master-detail** is the second pattern: the left pane is a persistent list, directory, category, workspace, or context selector and the right pane is the primary detailed content/workspace. The left pane is not an independent business-detail route. In compact mode collapse that context list into an app-owned drawer/sheet/pane trigger while the selected right-side content remains the page; do not push the left context as if it were a detail destination merely to mimic the expanded layout.
- Use sidebar-context master-detail when the characteristic structure is **left list + right rich detail/workspace**. Use standard route master-detail when master and detail are independently navigable pages, including **list + sub-list** and **list + item detail** flows.
- On expanded layouts, both master-detail modes own the full page shell. The left and right pane background/surface layers must extend from the physical top edge of the window to the bottom edge, including behind the status bar. Put each pane's title/header inside that pane and apply status-bar/safe-content insets to readable/interactive content only. Do not render one cross-page title first and begin the pane backgrounds below that title.
- Each pane owns its own surface and inset content. Avoid an extra full-width Scaffold/AppBar that visually cuts both pane backgrounds below the title; avoid double-applying status-bar insets inside nested pane content. Standard route, sidebar-context, and settings-style pane headers share the same safe-top geometry, fixed 48dp leading slot, and title start position. Keep that slot even when a pane has no leading action, and do not draw horizontal/vertical divider lines between pane headers or the two panes.



## FlutterDesign-equivalent non-desktop navigation shells

- `AppAdaptiveNavigationBar` owns one destination/state model for both presentations. Portrait uses the bottom bar; landscape uses a 232dp sidebar, widened to 264dp at the large-screen threshold. The landscape sidebar owns an opaque `surfaceContainerLow` layer with only the top-right/bottom-right 12dp corners rounded, then renders app icon + bold title, an optional pill-shaped icon+label quick action, and icon+label destinations. Do not draw a divider or border between the sidebar and page content; hierarchy comes from the distinct surfaces and spacing. Selection uses one moving indicator (280ms cubic `0.2,0,0,1`; reduced motion = 0ms) rather than two independent instant color swaps. Orientation changes preserve destination identity/state and must not synthesize a different route model.


- `AppAdaptiveMasterDetailLayout` resolves the master pane to 360dp at 840–1199dp and 412dp at >=1200dp. The standard route master-detail default is flush: zero outer padding, zero pane gap, zero detail radius, `surface` master surface, and `surfaceContainerLow` detail surface; both panes stay opaque, matching the FlutterDesign content surfaces, and an explicit `masterColor`/`detailColor` override still wins. It must not insert a visual divider between panes. A deliberately inset/decorated product layout may override those presentation values explicitly; the master-width breakpoints remain canonical.

- `AppSidebarLayout` and `AppSidebarMasterDetailLayout` are context content surfaces, not navigation: the context sidebar defaults to an opaque `surfaceContainerLow` and the page/detail content to an opaque `surface` in both the wide and compact presentations. Only the window root and the navigation may reveal a platform material, so these content surfaces never read an acrylic/desktop-material state; an explicit `sidebarColor`/`contentColor`/`detailColor` override still wins.

- Standard route master-detail keeps preview selection separate from explicit selection. Compact mode enters a real detail page with Back semantics; expanded mode presents the same master/detail state side by side. Width/orientation changes must not silently turn a preview into explicit navigation or discard detail state.
- `AppSidebarMasterDetailLayout` is a separate context-shell pattern: breakpoint 840dp, normal sidebar width 320dp, compact width clamped from 240dp through 88% of the viewport, application-owned overlay duration 180ms with `easeOutCubic`, scrim alpha 0.32, and 8dp open elevation. Expanded layouts also expose an explicit sidebar expanded/collapsed state: open uses 192ms `easeOutCubic`, close uses 160ms `easeInCubic`, the sidebar travels 0.5 of its width, and the primary detail travels 1.0 of that width without replacing its state. The right detail remains the primary compact page and the left context pane is revealed instead of pushed as a fake detail route.

- `AppSidebarLayout` is the lower-level parallax primitive, not a replacement for sidebar-context master-detail semantics. Its stable 64dp header stays fixed; sidebar width resolves to 28% of available width clamped to 248–428dp. Do not draw a 1dp edge, gradient edge, divider, or border between its sidebar surface and content surface; express hierarchy with tonal surfaces and spacing. Motion parameters are owned by `motion-performance.md`.
- Wide pane surfaces extend behind the status bar to the physical top edge. Each pane owns its own header and safe-content insets. Do not put both panes below one cross-page top bar or double-consume status-bar padding.
- Page-shell showcase entries (`NavigationBar`, `NavigationRail`, `AppAdaptiveNavigationBar`, both master-detail modes, `AppSidebarLayout`, `AppPinnedMultiSelectLayout`, independent-page transition, and page-level FAB) use the complete destination viewport instead of a fixed preview card.

## Lazy lists and grids

- Every explicit `key` in `LazyColumn`, `LazyRow`, `LazyVerticalGrid`, or paging items must be stable and unique in the visible data set.
- Network/database page merges must deduplicate by a stable business key before the UI consumes them. Do not “fix” duplicate-key crashes by removing useful keys.
- Avoid list keys based on current index when items can insert/remove/reorder.
- Keep item content types stable where `contentType` can improve reuse for heterogeneous large lists.
- Expensive list filtering/sorting/grouping belongs in state/repository transformations or memoized derived state, not repeated in each item composition.
- Preserve list state intentionally across tab/category navigation when users expect return-to-position behavior.

## Paging and refresh

- Model initial load, refresh, append, empty, end-of-list, and error semantics separately when the UX differs.
- Refresh should normally preserve existing useful content until replacement data is ready rather than blanking the screen.
- Prevent concurrent duplicate page requests with explicit loading/request identity controls.
- Append merges must deduplicate using domain identifiers.
- A failed append should not destroy previously loaded pages.
- Retry must target the failed operation and remain bounded.
- Use Paging 3 when its source/remote mediator/load-state machinery materially matches the product. Do not add Paging solely to display a small fixed list.

## Selection and multi-select

- Selection state belongs to stable item ids, not row positions.
- When data refresh removes items, reconcile selection deterministically.
- Bulk actions operate on the explicit selected-id set and must not depend on currently composed rows.
- Large-screen preview selection must not be mistaken for explicit destructive-action selection.
- Selection affordances must remain accessible to touch, keyboard/D-pad, and TalkBack semantics where those inputs are supported.

## Search/filter state

- Debounce only operations that benefit from it (for example remote typeahead); do not add artificial delay to local deterministic filtering.
- Cancel stale search requests when a newer query supersedes them.
- Route-provided query/filter state should initialize the ViewModel once and should not retrigger the same request on every recomposition.
- Complex search configuration may be serialized as a compact route parameter when necessary, but durable business data should be reloaded by id/repository rather than embedded in a route.

## Validation

- Test rapid repeated navigation and Back through nested/transient layers.
- Resize/rotate representative adaptive flows and verify state/selection/scroll continuity.
- Exercise duplicate input data and verify list keys remain unique after merge.
- Test refresh + append failure with existing content retained.
- Verify selection remains correct after reorder, removal, paging, and refresh.

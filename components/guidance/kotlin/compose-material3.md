# Compose, Material 3, Views, and Custom Drawing

Ongoing Android UI rules. Prefer platform and Material primitives before custom rendering.

## Material 3 and theme

- Derive screen/component colors from `MaterialTheme.colorScheme` semantic roles. Do not hard-code screenshot colors into business screens.
- Keep typography and shapes centralized. A component may define local dimensions when they are truly component geometry, not a second product theme.
- Selected/hover/focused/pressed/disabled/error states must remain distinguishable without relying on color alone.
- Use standard Material 3 controls for buttons, FABs, text fields, switches, checkboxes, radios, sliders, chips, menus, dialogs, sheets, navigation, progress, and standard surfaces unless a concrete product requirement cannot be expressed with them. Use `AppToastHost` instead of `SnackBar` for transient notifications.
- For FlutterDesign wavy progress parity, use `AppWavyProgressIndicator.kt`, which delegates to Material 3 Expressive `LinearWavyProgressIndicator` and `CircularWavyProgressIndicator`. These APIs require `androidx.compose.material3:material3:1.5.0-alpha29` or newer. Do not redraw those shapes with Canvas when the official primitives are available.
- When most independent interactive items on a screen are buttons/tool actions, or one action area contains several peer operations, actions with clear standard semantics must prefer Material Icons with `IconButton`, icon-bearing menu items, or control-internal icons instead of repeated text buttons. This includes common actions such as back, search, add, edit, delete, refresh, share, download/upload, copy/move, media transport, sort/filter, and overflow. Use `Icons.AutoMirrored` or another direction-aware Material implementation whenever icon meaning depends on layout direction. Keep explicit text for primary confirmation/submission, unfamiliar or product-specific actions, icon-ambiguous actions, and high-risk/irreversible confirmation. Do not substitute custom glyph text, emoji, or ad-hoc drawn mini-icons for Material Icons. Every icon-only action requires a localized `contentDescription`/tooltip and an ordinary hit target of at least 48dp.
- Avoid “card everywhere” UI. Use cards for self-contained highlighted units; use plain surfaces, spacing, section headers, and dividers for settings/list/group structure.


## Edge-to-edge and insets

- Background/surface layers may extend behind system bars; readable/interactive content must consume the appropriate `WindowInsets`/safe drawing insets.
- Do not fake edge-to-edge by applying negative offsets or globally disabling inset handling.
- Own each inset once. Avoid nested Scaffold/components double-applying status/navigation-bar padding.
- Bottom bars/FABs/sheets must account for navigation/gesture insets. IME-aware screens must distinguish keyboard insets from permanent navigation insets.
- Test cutout, gesture navigation, three-button navigation, portrait, and landscape when the layout is affected.

## Compose state and recomposition

- Hoist state to the lowest common owner that actually needs it.
- Use `remember` for recomposition-local object retention and `rememberSaveable` only for small restorable presentation state.
- Use `derivedStateOf` when a frequently changing input feeds a derived value whose equality can reduce unnecessary recompositions; do not wrap every expression in it.
- Keep unstable mutable collections/objects out of hot composable parameters when stable immutable models can be passed instead.
- Avoid allocating formatters, parsers, paints, paths, heavy brushes, regexes, or large collections on every recomposition/frame.
- Use effects deliberately: `LaunchedEffect` for coroutine work keyed to lifecycle of stable inputs, `DisposableEffect` for register/unregister pairs, `SideEffect` for publishing successful composition state. Do not use effects as an alternate business-state architecture.

## Layout and adaptive UI

- Use `AppResponsiveCardGrid.kt` when a bounded collection needs different card widths or aspect ratios. It uses Foundation `Layout`, shares FlutterDesign's ordered row scoring and weighted width fitting, and retains keyed item composition during reflow. Hosts supply Material card content and `AppResponsiveCardSizing`; use Foundation lazy lists/grids for large uniform collections. The Kotlin asset composes all cards and does not claim Flutter's lazy sliver behavior.
- Text-heavy card collections can opt into `scaleWithText`; the component derives its size adjustment from Compose's effective body text conversion, retaining nonlinear platform font scaling without multiplying display density. Image aspect ratios remain unchanged. `AppMasterDetailPaneHeader` treats its standard height as a minimum so enlarged title/subtitle text can grow naturally.

- Design portrait/compact and landscape/expanded presentations separately where useful, but reuse the same business state, callbacks, route identity, and domain models.
- Breakpoints are presentation decisions, not permission to duplicate business logic.
- Prefer constraint-driven width/height and `WindowSizeClass`/window metrics over device-model checks.
- Keep controls within reachable touch targets and avoid fixed screenshot-sized widths that fail font scaling or smaller windows.
- Large-screen master/detail presentation should preserve the same explicit selection semantics when switching between single-pane and two-pane layouts.
- In a component showcase/gallery APK, page-shell controls such as `NavigationBar`/`NavigationRail`, drawer/sidebar layouts, adaptive master-detail, pinned multi-select/action layouts, and page-level FABs must be exercised as real full-screen destinations using the complete available viewport and real inset ownership. Do not validate them inside fixed-height preview cards, screenshot-sized canvases, or nested mini-pages; bounded preview surfaces remain appropriate for small controls such as buttons, fields, chips, menus, dialogs, and file-picker triggers.

## FlutterDesign-equivalent non-desktop control showcase

- The parity showcase follows FlutterDesign's current control catalog order and metadata; do not hard-code a catalog count because package-owned controls may be added independently. `AppLiquidGlassBottomBar` and `AppWavyProgressIndicator` are app-owned parity controls and must remain visibly labelled as owned; standard Material controls are not.
- The showcase top level contains Controls, Pages, Animation, and Rules. Controls use exactly two columns in portrait and four in landscape, and every catalog entry opens its own interactive destination. Pages contains standard page-shell samples including Settings rather than mixing those templates into Controls. Animation owns complete motion demonstrations such as independent-page transitions, the exact app-owned Material dialog transition, the shared `AppDynamicIslandMessage` compact-to-message morph, sidebar motion, seamless-card transforms, and toast families. Rules show canonical raw Markdown in scrollable tabs instead of copying summaries into cards.

- `AppFilePicker` is application-owned UI: its button is at least 56dp high with 16dp horizontal/12dp vertical padding, a 20dp folder icon, 12dp gap, label + current selection, 8dp trailing gap, and chevron. The picker is fullscreen below 720dp width or 620dp height; otherwise it uses a 24dp dialog inset and a 900x640dp maximum surface. Header is 64dp with left 20/right 8 padding; the expanded location pane is 210dp. Up, refresh, current path, roots, filters, file/folder rows, selection, error, cancel, and select are all rendered by the app. Its location and filter menus use `AppAnchoredDropdown` with `AppCardMorphRevealTransition` and `AppStaggeredFadeReveal`, morphing from the trigger card source rectangle to the final menu rectangle via Rect lerp with constant 3dp micro corners capped at 4dp throughout the transition. Popup position places the selected item over the trigger at `anchor.top - menuPadding - selectedIndex * rowHeight` where `rowHeight = max(40dp, triggerHeight)`, matching trigger width and trigger card screen bounds exactly. Items stagger alpha by distance from `selectedIndex`, reduced motion settles immediately, close plays isomorphic reverse frames, content is laid out at final size without text scaling, and geometric reveals use only clip, translation, and rounded paths; do not fall back to `DropdownMenu` or `DropdownMenuItem`. `java.io.File` may enumerate only paths already accessible to the app; never launch SAF/OpenDocument/system file-picker UI as a fallback.
- `AppMoreWaysToOpen` uses PackageManager only as an Android adapter to enumerate real `ACTION_VIEW + data/mime` handlers. Its chooser is app-owned: fullscreen below 620dp width or 560dp height, otherwise 560x560dp with 24dp dialog inset; header is 64dp with left 20/right 8 padding, handler rows are 68dp, list vertical padding is 8dp, and the footer uses left/right 16dp, top 10dp, bottom 12dp. Selecting a row explicitly launches that handler; never call `Intent.createChooser` or expose raw `file://` URIs. Android 11+ manifests declare matching VIEW package visibility including the `content` scheme for content-URI handlers.
- Media/editor composites remain backend-neutral Material control layers. `AppVideoPlayer`, `AppImageViewerEditor`, `AppTextEditor`, and `AppMusicPlayer` own interaction state and callbacks but not decoder, export, storage, or actual media I/O.
- `AppSeamlessCard` captures the activated card's real window rectangle and transforms it into the actual target Material surface; the target may be a modal detail or another card. Modal targets may use scrim/background treatment, while card-to-card targets remain non-modal. Source and target content keep their own fixed layout extents during the geometry morph so text is handed off by opacity/light translation instead of glyph scaling or repeated reflow; dismissal reverses into the same source geometry. `AppToastHost`/`AppToastController` replace `SnackBar` and provide matching bottom, top-right, and top notification families with the SnackBar palette, 2dp lifetime progress, right-swipe removal in every position, bottom-stack scrolling, seamless selectable/copyable detail, pause/resume while detail is open, and reduced-motion support.
- `AppDynamicIslandMessage` is an application-owned message surface for compact-to-notification morphs: shared geometry is 120x27dp compact and 330x82dp notification, width/height/radius use the shared WinIsland-compatible 0.10 stiffness / 0.68 damping spring with 0.35 reverse-momentum retention and a 0.20 remaining-distance velocity cap, content enters over 220ms with a 7dp ease-out translation and exits over 280ms. Message text is always laid out at the final 330x82dp extent and revealed by clipping/opacity/translation, never glyph scaling. Android external display is a platform adapter using `TYPE_APPLICATION_OVERLAY` and the user-granted `SYSTEM_ALERT_WINDOW` special access; keep it non-focusable and limit touch handling to the visible island. Windows-only overlay mechanics are not part of Kotlin Design.
- `AppCategoryBar` is 52dp high, scrollable, has 20dp outer horizontal padding, 12dp label padding, 3dp selected underline with 3dp top radius, primary selected text, `onSurfaceVariant` unselected text, and label weight 500. Selection motion is defined in `motion-performance.md`.
- Page-level FAB is bottom-end with 24dp safe-edge distance and `secondaryContainer/onSecondaryContainer`. `AppPageHeader` owns an optional fixed 48dp leading slot, title, subtitle, and horizontal actions area; back remains an icon-only Material action with a normal >=48dp touch target. Master/detail pane headers preserve the same leading-slot/title start position on both panes even when one side has no leading action, and do not add divider lines between headers or panes.

- `AppAdaptiveMultiSelectActionBar` mobile presentation is a 64dp full-width bottom bar: select-all/clear and selected count form the fixed left information group, remaining actions occupy a right-aligned horizontally scrollable region, and hidden actions expose a forward affordance rather than compressing the count. `AppPinnedMultiSelectLayout` reserves the bar plus navigation-system safe inset so content is never covered.
- `AppCustomPaintedSignalControl` is permitted because it has no standard Material geometry. Its deterministic 176x112dp canvas uses 28dp rounded bounds inset by 1dp, a 9dp round-cap arc at radius 42dp, start `pi*0.78`, sweep `pi*1.44`, six intervals of ticks between radii 47/52dp, and knob radii 5.5/3.2dp. The centered percentage uses `headlineSmall` weight 700, followed by a 4dp gap and `labelMedium`; accessibility exposes label and value.

- Liquid-glass navigation uses `AppLiquidGlassPage(body = { ... }, bottomNavigationBar = { backdrop -> AppLiquidGlassBottomBar(..., backdrop = backdrop) })` from the selected widget asset. Add `implementation("io.github.kyant0:backdrop:1.0.6")`; it requires Kotlin 2.3.10+ and Compose 1.10.3+. Reuse one remembered page backdrop, mount the body once, and reserve bottom content padding for the overlay. Glass stays on navigation; ordinary content, buttons, dialogs and detail panes use Material surfaces. The Apache-2.0 upstream (https://github.com/Kyant0/AndroidLiquidGlass/tree/1.0.6) supplies actual backdrop effects: blur on API 31+ and lens refraction on API 33+. Lower API levels omit these effects upstream and must not be advertised as optically equivalent.

## Text, localization, accessibility

- User-visible strings belong in Android resources unless genuinely dynamic remote content.
- Do not disable font scale or clip enlarged text to preserve a screenshot-perfect layout.
- Icon-only actions require a localized content description unless intentionally decorative.
- Decorative images/icons should not create noisy accessibility nodes.
- Custom controls must expose role/state/value/actions through Compose semantics or classic View accessibility APIs.
- Ordinary interactive hit targets should be at least 48dp; a smaller visual glyph may sit inside a larger hit box.
- Keyboard/D-pad/focus behavior matters on tablets, ChromeOS, TV-like environments, hardware keyboards, and accessibility use. Custom focusable controls must have visible focus feedback.

## Classic Views and interop

- Existing stable XML/View UI does not need wholesale Compose migration. Use Compose for new surfaces when it reduces complexity and interoperate incrementally.
- `AndroidView`/`ComposeView` bridges must have explicit lifecycle/state ownership; do not hide long-lived mutable global state inside an interop adapter.
- Custom View constructors must be lightweight. Allocate reusable `Paint`, `Path`, shader helpers, and geometry holders once or on size/state changes rather than in every `onDraw`.
- Call `invalidate()`/`invalidateSelf()` only when visual state changes; call `requestLayout()` only when measured geometry changes.
- Drawing code must respect bounds, density, layout direction where semantically relevant, alpha, color filters, and hardware acceleration constraints.

## Custom drawing gate

Create a custom `Canvas`, `View`, `Drawable`, or Compose `drawBehind` component only when at least one is true:

- the visual geometry is not represented by a standard component;
- direct manipulation requires a custom hit/visual relationship;
- visualization/preview content is inherently graphical;
- a lightweight Drawable is materially simpler than assembling a hierarchy.

Do not custom-draw standard form controls, menu rows, dialogs, buttons, switches, sliders, text inputs, or navigation simply to restyle them.

Reusable samples live in `assets/widgets/`:

- `AdaptiveSplitHandle.kt`: Compose two-pane ratio drag handle with pointer, keyboard, focus, hover, semantics, 120ms state animation, bounded over-drag, and spring release;
- `WindowPreviewView.kt`: bounded custom window-preview visualization;
- `DefaultAppIconDrawable.kt`: generated fallback icon without IO in draw;
- `DesktopWallpaperDrawable.kt`: cached-shader decorative background Drawable.
- `AppFilePicker.kt`: application-owned Material 3 file-browser dialog; Compose draws the complete chooser and `java.io.File` enumerates only locations the app can already access. It must not invoke SAF/OpenDocument or a system file picker.
- `AppOpenWithPicker.kt`: application-owned Material 3 handler picker backed by Android package-manager results; it renders its own responsive fullscreen/dialog chooser with `LazyColumn` and `ListItem`, never `Intent.createChooser` or the system Open With UI, and explicitly launches only the handler selected in-app.

- `AppVideoPlayer.kt`: backend-neutral Material 3 video control surface with transport, seek, volume/mute, speed, fullscreen callback, and brightness/contrast/saturation controls. The host owns decoding, subtitles, audio tracks, hardware acceleration, and actual media IO through its mpv/Media3/other adapter.
- `AppImageViewerEditor.kt`: Material 3 image viewing/editing surface with live crop viewport, aspect ratio, quarter-turn rotation, zoom, brightness, contrast, saturation, reset, and apply state. The host owns bitmap decoding, pixel export, and file writes.
- `AppTextEditor.kt`: Material multi-line editor with bounded local undo/redo history, editable/read-only state, line/character status, and explicit save callback.
- `AppMusicPlayer.kt`: backend-neutral Material 3 music control surface with track metadata, previous/next, timeline, volume, shuffle, repeat, and playlist callback.
- `AppSeamlessCard.kt`: source-rect Material container transform for modal-detail or card-to-card targets, with fixed-layout text handoff, reverse dismissal, and reduced-motion behavior.
- `AppDynamicIslandMessage.kt`: application-owned compact-to-notification island surface with the shared geometry/spring/timing contract, fixed final text layout, reduced-motion support, and an Android external-overlay adapter contract.
- `AppToast.kt`: application-owned `SnackBar` replacement with bottom, top-right, and top toast stacks using the SnackBar palette, a 0.70 -> 1 bottom entrance scale, 2dp lifetime progress, right-swipe removal in every position, bottom-stack scrolling, seamless text detail, pause/resume, and copy support.

Media/editor composite assets must expose typed state and callbacks instead of binding the design skill to a decoder library. A showcase must exercise state changes and callbacks; static screenshots do not count as functional control verification.

When copying a sample, replace `com.example.kotlindesign.widgets`, remove unused capabilities, theme it from the host app, and keep business models/callbacks outside the asset. Platform-wrapper assets do not weaken the rule to prefer AndroidX/Material primitives; they exist to standardize correct integration of those primitives.

## Validation

- Run Compose preview/screenshot/UI tests where they add value, but validate final behavior on an Android runtime for insets, focus, font scaling, and input.
- Check light/dark themes and at least one enlarged font scale on affected screens.
- For custom drawing, inspect small/large bounds, alpha, RTL if relevant, and accessibility semantics.
- Use Layout Inspector/Compose tooling or tracing when recomposition/layout behavior is uncertain rather than guessing.

## Standard settings switch

Use `AppSettingsSwitch.kt` for settings toggles. It delegates to Material 3 `Switch`, adding the Check icon when checked and Close when unchecked through `thumbContent`; the host owns checked state and callback. Icons are decorative, while Material owns colors, animation, enabled state and accessibility.

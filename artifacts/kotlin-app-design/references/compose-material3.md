# Compose, Material 3, Views, and Custom Drawing

Ongoing Android UI rules. Prefer platform and Material primitives before custom rendering.

## Material 3 and theme

- Derive screen/component colors from `MaterialTheme.colorScheme` semantic roles. Do not hard-code screenshot colors into business screens.
- Keep typography and shapes centralized. A component may define local dimensions when they are truly component geometry, not a second product theme.
- Selected/hover/focused/pressed/disabled/error states must remain distinguishable without relying on color alone.
- Use standard Material 3 controls for buttons, FABs, text fields, switches, checkboxes, radios, sliders, chips, menus, dialogs, sheets, navigation, progress, snackbars, and standard surfaces unless a concrete product requirement cannot be expressed with them.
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

- Design portrait/compact and landscape/expanded presentations separately where useful, but reuse the same business state, callbacks, route identity, and domain models.
- Breakpoints are presentation decisions, not permission to duplicate business logic.
- Prefer constraint-driven width/height and `WindowSizeClass`/window metrics over device-model checks.
- Keep controls within reachable touch targets and avoid fixed screenshot-sized widths that fail font scaling or smaller windows.
- Large-screen master/detail presentation should preserve the same explicit selection semantics when switching between single-pane and two-pane layouts.
- In a component showcase/gallery APK, page-shell controls such as `NavigationBar`/`NavigationRail`, drawer/sidebar layouts, adaptive master-detail, pinned multi-select/action layouts, and page-level FABs must be exercised as real full-screen destinations using the complete available viewport and real inset ownership. Do not validate them inside fixed-height preview cards, screenshot-sized canvases, or nested mini-pages; bounded preview surfaces remain appropriate for small controls such as buttons, fields, chips, menus, dialogs, and file-picker triggers.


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

- `AdaptiveSplitHandle.kt`: Compose two-pane ratio drag handle with pointer, keyboard, focus, hover, and semantics support;
- `WindowPreviewView.kt`: bounded custom window-preview visualization;
- `DefaultAppIconDrawable.kt`: generated fallback icon without IO in draw;
- `DesktopWallpaperDrawable.kt`: cached-shader decorative background Drawable.
- `AppFilePicker.kt`: application-owned Material 3 file-browser dialog; Compose draws the complete chooser and `java.io.File` enumerates only locations the app can already access. It must not invoke SAF/OpenDocument or a system file picker.
- `AppOpenWithPicker.kt`: application-owned Material 3 handler picker backed by Android package-manager results; it uses `AlertDialog`, `LazyColumn`, and `ListItem`, never `Intent.createChooser` or the system Open With UI, and explicitly launches only the handler selected in-app.

When copying a sample, replace `com.example.kotlindesign.widgets`, remove unused capabilities, theme it from the host app, and keep business models/callbacks outside the asset. Platform-wrapper assets do not weaken the rule to prefer AndroidX/Material primitives; they exist to standardize correct integration of those primitives.

## Validation

- Run Compose preview/screenshot/UI tests where they add value, but validate final behavior on an Android runtime for insets, focus, font scaling, and input.
- Check light/dark themes and at least one enlarged font scale on affected screens.
- For custom drawing, inspect small/large bounds, alpha, RTL if relevant, and accessibility semantics.
- Use Layout Inspector/Compose tooling or tracing when recomposition/layout behavior is uncertain rather than guessing.

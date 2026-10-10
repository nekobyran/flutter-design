# Reusable Kotlin custom controls

These files are selective source assets for native Android/Kotlin projects. They are not a widget framework and must not be imported wholesale.

## Selection rule

Use Material 3, Compose Foundation, AndroidX, or Android platform controls whenever they already provide equivalent visuals, interaction, accessibility, or geometry. The existence of a file here never justifies replacing a standard Button, Switch, Slider, TextField, Dialog, Menu, NavigationBar, progress indicator, or standard surface with custom drawing.

Copy a file only when the target project has the same genuinely missing custom behavior. Replace `package com.example.kotlindesign.widgets` with the target package and keep only dependencies required by the selected file.

## Assets

- `AdaptiveSplitHandle.kt`: Compose two-pane ratio handle with a 48dp interaction target, pointer drag, keyboard adjustment, progress semantics, 120ms hover/focus/drag state animation, 20% bounded over-drag, and spring release.
- `WindowPreviewView.kt`: custom Android `View` for lightweight window/desktop preview geometry when no standard control represents the required visualization.
- `DefaultAppIconDrawable.kt`: small generated fallback icon `Drawable`; performs no I/O from `draw()`.
- `DesktopWallpaperDrawable.kt`: lightweight reusable wallpaper/background `Drawable` with cached drawing state.
- `AppFilePicker.kt`: application-owned Compose Material file browser; renders its own dialog, enumerates app-accessible paths with `java.io.File`, and never launches SAF/OpenDocument or a system picker.
- `AppVideoPlayer.kt`: backend-neutral Compose Material 3 video controls with timeline, transport, volume/mute, speed, fullscreen callback, and picture-adjustment state; host adapters own mpv/Media3/other decoding and media IO.
- `AppImageViewerEditor.kt`: Compose Material 3 image viewer/editor with crop viewport/aspect, 90-degree rotation, zoom, brightness, contrast, saturation, reset, and apply state; host code owns decoding/export.
- `AppTextEditor.kt`: Compose Material multi-line editor with bounded undo/redo history, status, read-only mode, and explicit save callback.
- `AppMusicPlayer.kt`: backend-neutral Compose Material 3 music controls with metadata, timeline, previous/next, volume, shuffle, repeat, and playlist callback.
- `AppOpenWithPicker.kt`: application-owned Material 3 "more ways to open" picker; queries visible `ACTION_VIEW` handlers with `PackageManager`, presents them inside the app with the FlutterDesign-equivalent responsive 560x560/fullscreen chooser, never invokes `Intent.createChooser`, and launches only the exact selected `ComponentName` with read-URI permission.
- `FlutterDesignMotion.kt`: exact shared non-desktop FlutterDesign motion constants and cubic/three-point easing equivalents for route, sidebar, content-switcher, menu, dialog, multi-select, category, and split-handle behavior.
- `AppLiquidGlassBottomBar.kt`: app-owned navigation using Apache-2.0 AndroidLiquidGlass / Backdrop (`io.github.kyant0:backdrop:1.0.6`). `AppLiquidGlassPage` records one live page layer and passes its backdrop to the bottom bar. Upstream blur requires API 31+, and lens refraction requires API 33+. Material tab semantics and reduced-motion selection are retained; dialogs, buttons and detail panes do not receive glass.
- `AppWavyProgressIndicator.kt`: thin Compose wrappers for official Material 3 Expressive `LinearWavyProgressIndicator` and `CircularWavyProgressIndicator`; no custom Canvas reimplementation.
- `AppIndependentPageSwitcher.kt`: independent-page push/pop implementation using the shared 260/300ms, 0.16W asymmetric shared-axis/fade-through contract with an opaque route surface and reduced-motion path.
- `AppDesignControls.kt`: reusable Compose implementations for FlutterDesign-owned adaptive navigation, standard/sidebar master-detail, parallax sidebar, category bar with a fixed trailing `actions` slot, the `AppSettingsPage` category-tab standard settings page (highlighted section titles, divider-free detail content, Save/Restore Defaults with a confirmation dialog), content switcher, page header, action menu/submenus, Material dialog, multi-select/pinned layout, and custom-painted signal control.
- `AppSeamlessCard.kt`: source-rect container transform that can target either a modal detail surface or another non-modal card; source/target content keep fixed layout extents so text is handed off without glyph scaling or repeated reflow, and dismissal reverses into the same source geometry.
- `AppToast.kt`: bottom, top-right, and top toast families with lifecycle progress, stacked/scrollable bottom notifications, right-swipe removal, seamless detail expansion, selectable/copyable text, and reduced-motion behavior.
- `AppDynamicIslandMessage.kt`: application-owned Dynamic Island message surface with shared 120x27dp -> 330x82dp geometry, WinIsland-compatible spring constants, 220ms content entrance, 280ms exit, fixed final text layout, and an Android platform-adapter contract for TYPE_APPLICATION_OVERLAY external messages.
- `AppAnchoredDropdown.kt`: application-owned anchored dropdown menu and morph reveal transitions; implements public `AppCardMorphRevealTransition`, `AppStaggeredFadeReveal`, and `AppFadeExpandTransition`. Morphs trigger card source rectangle to the final menu rectangle via Rect lerp, keeping corner radius constant (3dp default, 4dp max) without height collapse. The custom `PopupPositionProvider` aligns popup top at `anchor.top - menuPadding - selectedIndex * rowHeight` with `rowHeight = max(40dp, triggerHeight)`, so selected item screen position and size match the trigger card exactly, with menu width equal to the trigger. Other items stagger alpha by distance from `selectedIndex` (closest items appear first), respects reduced-motion settings, preserves isomorphic reverse frames on dismissal, lays out content at final size without text scaling, and reveals geometry strictly through clip, translation, and rounded paths.
- `AppCircularCapacityIndicator.kt`: usage-only circular capacity arc with no full background track, transparent center by default, centered percentage/title, Material primary/secondary/tertiary tier colors, reduced-motion handling, and accessibility state.
- `AppPagedProjectList.kt`: non-infinite project grid with a fixed configurable page size, responsive column count, empty/controlled/uncontrolled page handling, and 48dp first/previous/next/last navigation plus current/total page reporting.
- `AppSettingsSwitch.kt`: standard settings toggles use `AppSettingsSwitch` for check/cross decorative thumb icons; it only wraps Material 3 `Switch`, which keeps owning colors, geometry, semantics, and animation.
- `AppResponsiveCardGrid.kt`: bounded mixed-card grid using Foundation Layout and AppResponsiveCardSizing (minimum/preferred/maximum width, explicit height or aspect ratio, flex). It uses the same row scoring and weighted width fitting as FlutterDesign, preserves keyed item composition, supports RTL, scrolling, interruptible reflow and reduced motion. All items are composed; use a Foundation lazy grid for large uniform collections.



## Integration requirements

- Preserve accessibility semantics and minimum touch/keyboard target behavior.
- Keep `onDraw()`/`draw()` allocation-free on steady frames where practical; cache `Paint`, shader, path, and text helpers instead of rebuilding them each frame.
- Do not perform disk, network, package-manager, decoding, or other blocking I/O from drawing methods.
- Derive reusable colors from the target theme when integrating rather than hard-coding product branding into generic assets.
- Reusable controls must compile in the target Android source set and receive a real interaction/render smoke check when their behavior is user-visible.
- `AppOpenWithPicker.kt` requires the host manifest to declare the Android 11+ `<queries>` intent visibility needed for the MIME types the app enumerates; it accepts content URIs and must not publish raw `file://` URIs.

## Verification baseline

The twenty-three Kotlin source files in this directory are verified together by the packaged skill verifier and should be compile-checked in the target Android/Compose project after adaptation. Target projects still need their own behavior verification after package or API adaptation.

# Reusable Kotlin custom controls

These files are selective source assets for native Android/Kotlin projects. They are not a widget framework and must not be imported wholesale.

## Selection rule

Use Material 3, Compose Foundation, AndroidX, or Android platform controls whenever they already provide equivalent visuals, interaction, accessibility, or geometry. The existence of a file here never justifies replacing a standard Button, Switch, Slider, TextField, Dialog, Menu, NavigationBar, progress indicator, or standard surface with custom drawing.

Copy a file only when the target project has the same genuinely missing custom behavior. Replace `package com.example.kotlindesign.widgets` with the target package and keep only dependencies required by the selected file.

## Assets

- `AdaptiveSplitHandle.kt`: Compose two-pane ratio handle with a 48dp interaction target, pointer drag, keyboard adjustment, progress semantics, hover/focus feedback, and no mandatory motion.
- `WindowPreviewView.kt`: custom Android `View` for lightweight window/desktop preview geometry when no standard control represents the required visualization.
- `DefaultAppIconDrawable.kt`: small generated fallback icon `Drawable`; performs no I/O from `draw()`.
- `DesktopWallpaperDrawable.kt`: lightweight reusable wallpaper/background `Drawable` with cached drawing state.
- `AppFilePicker.kt`: application-owned Compose Material file browser; renders its own dialog, enumerates app-accessible paths with `java.io.File`, and never launches SAF/OpenDocument or a system picker.
- `AppOpenWithPicker.kt`: application-owned Material 3 "more ways to open" picker; queries visible `ACTION_VIEW` handlers with `PackageManager`, presents them inside the app, never invokes `Intent.createChooser`, and launches only the exact selected `ComponentName` with read-URI permission.

## Integration requirements

- Preserve accessibility semantics and minimum touch/keyboard target behavior.
- Keep `onDraw()`/`draw()` allocation-free on steady frames where practical; cache `Paint`, shader, path, and text helpers instead of rebuilding them each frame.
- Do not perform disk, network, package-manager, decoding, or other blocking I/O from drawing methods.
- Derive reusable colors from the target theme when integrating rather than hard-coding product branding into generic assets.
- Reusable controls must compile in the target Android source set and receive a real interaction/render smoke check when their behavior is user-visible.
- `AppOpenWithPicker.kt` requires the host manifest to declare the Android 11+ `<queries>` intent visibility needed for the MIME types the app enumerates; it accepts content URIs and must not publish raw `file://` URIs.

## Verification baseline

The six Kotlin files in this directory are compile-checked together in a minimal Android/Compose fixture using the configured D/H-drive Android/JDK toolchain. Target projects still need their own compilation and behavior verification after package or API adaptation.

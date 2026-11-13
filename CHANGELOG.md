## 1.5.10+4054

- 液态玻璃改为自研 `flutter_design_glass` 路径包，替换 `liquid_glass_widgets: 1.11.0`；包内提供独立 Flutter API 与自有着色器 `shaders/flutter_design_glass.frag`。FlClash v0.9.3 仅作为视觉与交互参考，未复用其源码、着色器、素材或协议。
- `AppLiquidGlassPage` / `AppLiquidGlassBottomBar` 的公共用法、导航回调与 Material 降级路径保持不变；组件目录、使用要求与来源文档同步更新。
- 标准模板 manifest 升级至 44，发布标签 v1.5.10，更新资产 `flutter-app-design-standard-template44.zip`；模板与根 pubspec 使用 `flutter_design_glass` 本地路径依赖，manifest 纳管其 pubspec、Dart 入口、着色器和 LICENSE。

## Web FastStart / Template 40 — 2026-10-27

- Align font preloads with Flutter's Fetch requests and observe their completion without consuming the engine's response. Keep runApp parallel with resource loading, and insert managed preload links after the configured base URL.
- Include both maintained WebView forks in the reusable package ZIP through the template source inventory: 197 runtime source and license files, with generated caches and examples excluded.
- Update public consumer checks for independent mobile landscape navigation, the published 13sp / 28dp desktop density, optional grid sizing and the current rules editor.
- Verify with Flutter 3.47.8 / Dart 3.13.7, including actual extracted-ZIP dependency resolution, component discovery, analysis and public consumer tests. The same-Wasm preload experiment passed its 16 desktop plus 2 mobile protocol; desktop first-frame medians were 242.335ms and 217.665ms, with the candidate faster in 7 of 8 pairs.
- Deliver Web startup tooling and template/package source. Native application binaries retain the 1.5.8 release identity below.

## 1.5.8+4052

- 修正公共主从比例条的绘制层级，让比例条右侧越界区域完整显示在详情层之上，不再被 detail 遮挡；拆分比例、命中区域与既有边界约束保持不变。
- 本版仅包含布局绘制顺序修复，不改变 C++、`AppSlider`、规则编辑器或更新器。1.5.7 的导出、规则持久化与下游集成能力按继承状态记录，不作为 1.5.8 重测结论。
- 六门禁已通过：format、analyze、483 项回归、Windows Release、Web Wasm 与三 ABI Android Release；模板 39 的 317 个受管文件、373 个归档条目及更新传播均通过。新版 Windows / Android 布局与路由运行验收均通过，包含比例条右侧过拖可见、松手及返回重进恢复细条、移动横屏独立导航、完整详情 surface 随位移渐显和横竖屏状态保留；Android 使用独占 MuMu5 验收，冷启动 694ms，已关闭该实例并恢复桌面前台。

## 1.5.7+4051

- Restore public conversation avatars, trailing metadata and shared swipe/menu actions, including context-menu keyboard shortcuts for compact title-only rows. Reuse flutter_slidable while retaining desktop density, text scaling and the shared material boundary.
- Restore reusable Material dialog content and text input for current consumers, including password input without trimming or suggestions, cancellation and inline validation.
- Reject template updates that need an ownership baseline instead of reporting a successful no-op. Verify live path propagation, owned template updates and preservation of business forks through the public update command.
- Fix the Windows custom title bar `WM_NCACTIVATE` branch in the public window chrome host so it no longer returns 0 and vetoes owner deactivation, allowing Save As to activate; minimize remains on the default path. Follow Microsoft WM_NCACTIVATE and Chromium `HWNDMessageHandler::OnNCActivate`.

## 1.5.6+4050

- Add public automatic page Back handling using Flutter route dismissal semantics; standard independent pages share the same component and preserve custom leading actions.
- Render capacity usage with the existing circular wavy progress component, including continuous wave motion and reduced-motion support.
- Add optional title-only chat/project sidebars with compact desktop rows, single-project direct lists and automatic page Back; retain the original grouped presentation and mobile touch sizes.
- Apply the shared desktop density ramp: 13/18 working text with 12/16 supporting text, 28dp single-line navigation rows that still grow with the text scaler, and a public `AppResponsiveGridDensity` preset with 128dp desktop catalog cards. Explicit grid sizes keep priority.
- Connect the existing consumer update command to the ownership-aware template updater. Package path consumers read current upstream component source; managed template copies update through the same command while business forks remain intact.

## 1.5.5+4049

- Restore Android Release compatibility with the stable flutter_inappwebview 6.1.5 plugin by using AGP 8.13.2, supported by the current Flutter toolchain. Keep the optimized R8 pipeline and original Release signing.
- Align the initialized Android template with the same stable plugin baseline; cap Gradle workers and heap for the verified local build. Template 34 retains the Windows desktop typography, shared root material and public component contracts from 1.5.4.

## 1.5.4+48

- Keep sidebar master-detail and chat/project detail surfaces opaque in wide and compact presentations. The root, title bar and navigation retain their shared acrylic material; explicit caller colors remain controlled.
- Verify the public split handle with real gesture geometry: 20% overdrag, a 24dp limit in both directions, spring return and route-return reset. Its existing interaction implementation remains unchanged.
- Synchronize the corrected components and discovery notes into standard template 33.

## 1.5.3+47

- Align desktop typography with Windows effective-pixel roles and fluent_ui: Segoe UI with Microsoft YaHei UI fallback, explicit line heights, regular/semibold weights, and 18/24 compact pane headings. Windows font selection is automatic for package consumers.
- Keep body/caption text at 14/20 and 12/16 while separating DPI, accessibility text scaling and application preference. Preserve the mobile typography and touch layout.
- Give desktop catalog cards 16dp gutters/padding and 152dp height with readable widths; increase settings section spacing. The desktop layout no longer forces extra columns to maximize density.
- Publish template 32 with the shared theme/components and a matching named Release update asset.

## 1.5.2+46

- Refined automatic desktop density using Fluent UI typography and Material compact controls: 32dp control minimums, 40dp category bars that grow with text, and tighter standard settings spacing. Display DPI, nonlinear system text scaling and application text preferences remain separate.
- Replaced sparse desktop catalog layouts with 136dp bilingual information cards. A 1200x900 catalog fits 30 complete cards; mobile cards retain their touch layout. Text scale changes now apply responsive grid geometry immediately, avoiding overflow during reflow.
- Added public `AppWebPage`, `AppWebPageController` and `AppWorkspaceTabBar`, backed by flutter_inappwebview. Mobile uses a top action bar and bottom address bar; desktop adds reorderable tabs and a top address bar. Native tab views retain their engines and browsing state across switching and reordering.
- Fixed Windows navigation cancellation caused by enabling URL interception without a callback. Verified real navigation, favicons, history, address submission, favorites, action menus, tab cleanup and zero document reloads during tab reorder.
- Synchronized standard template 31, component discovery requirements and the showcase. Kotlin Design remains an independent project.

## 1.5.1+45

- Fixed a native Windows shutdown crash in the reusable chrome plugin. The engine disconnects its messenger before destroying registrar-owned plugins; `WindowChromeHost` now releases only native window hooks and resources in its destructor, leaving message handlers to their engine owner.
- The correction ships through the public Windows plugin, package and standard template 28. No Flutter SDK patch, accessibility suppression or change to running-window material behavior is involved. Android, Web and Kotlin source behavior is unchanged.

## 1.5.0+44

- Added public `AppMotionEffects`, `AppMotionEffectController`, `AppMotionValues` and `AppMotionDamping`: composable fade, logical-pixel move, corner radius, scale and radians rotation. Official analytic underdamped, critical and overdamped springs preserve each channel's current value and velocity when targets change; reduced motion settles immediately. The showcase has a real interactive consumer and Compose has the matching reusable effects.
- Desktop master-detail, settings, page headers and sidebars now share the navigation width profile and compact geometry, with opaque secondary surfaces and desktop pane corners. Mobile geometry and the full 1:6 through 6:1 resize range remain intact.
- Moved component usage/recipes out of Skill text into query-owned requirements. MCP 2.2.0 and the `flutter_design_components` executable share one provider and accept multiple Chinese or English names per call, returning usage, requirements, public imports and platform sources. MCP initialization and tool discovery include the basic Skill text.
- Promoted the showcase to the public package core: `FlutterDesignShowcaseApp` and `runFlutterDesignShowcase`. Catalog Chinese labels and English API names come from the same query metadata; embedded hosts load package assets correctly.
- Standard template 27 carries the reusable effects, updated desktop forms, text preferences and policy-only Skill partitions. Package delivery includes the CLI and requirements data for independent consumers.

- Desktop controls keep compact density while shared Material typography uses readable desktop roles instead of reducing every font by one factor.
- Added public `AppTextScale`, `AppTextScalePreferences` and `AppTextScaleSetting`. Application text preferences preserve the system nonlinear TextScaler once, do not multiply display DPI, preview immediately, save on release and restore independently of system accessibility settings.
- The showcase standard settings page exposes the desktop text preference. The initialized template loads it before native first frame and after Web first frame; mobile presentation keeps its original system text scaling.
- Reuses the official Flutter Windows settings watcher and official shared_preferences storage, with desktop role typography informed by fluent_ui.
- Text-heavy responsive grids can opt into `scaleWithText`; shared pane headers grow naturally with text. Desktop navigation rows, selected indicators and drag coordinates share measured text geometry. Kotlin's reusable grid and pane header follow the same accessibility contract.

## 1.4.1+43

- Added public `AppSliderOverlay`, using the upstream local-overlay ownership solution for Flutter #190357. Official Slider painting, keyboard input, value indicators and adjustable semantics are preserved; showcase/media sliders no longer serialize orphan nodes in pushed pages or dialogs. Incremental semantics packets are verified during keyboard and drag interaction. The standard template is now version 25 with 82 managed files and 135 archive entries.
- Completed MCP 2.1.0 Tools/Resources/Roots transfer, real official DTD resource reading and independent extracted-ZIP consumption. Reunited the remaining local main history and the runtime-foundation branch in the delivery source. Fixed Web shell focus before first layout and eager native demo-file creation on unrelated browser pages. Formal release acceptance remains separate from these source/test results.

- `AppSidebarLayout` and `AppSidebarMasterDetailLayout` are context content surfaces, not navigation: the context sidebar now defaults to an opaque `surfaceContainerLow` and the page/detail content to an opaque `surface` in both the wide and compact presentations, independent of whether the desktop material is armed. The explicit `sidebarColor` / `contentColor` / `detailColor` overrides still win.
- `AppAdaptiveMasterDetailLayout` keeps its primary master pane on the existing window-root material semantics, while the secondary detail pane now defaults to an opaque `surfaceContainerLow` so the desktop material never shows through a side/detail page. An explicit `masterColor` / `detailColor` override still wins.
- Restored the global feedback layer lost during the rebase: `AppToastScope` sits above the shell navigator so every route shares one toast controller, `AppToastHost` stays inside the shell and inherits the `WindowChrome` caption inset, and the restored `AppLifecycleListener` stops the web showcase server before the app exits.
- Restored the loopback web showcase service (`app_web_showcase_server` conditional export with io/stub plus its `main.dart` wiring): MIME types, caching, `no-sniff`, Windows path-traversal rejection and route fallback.
- Restored OpenWith real icons end to end: Dart `AppOpenWithEntry.icon` decoding and `RawImage` rendering with a `CircleAvatar` fallback, a Windows native bridge (shipped in the `flutter_design_windows` plugin) that extracts icons through `SHLoadIndirectString` / `SHDefExtractIconW` with an `ExtractIconExW` fallback and converts BGRA to RGBA, and the Kotlin `AppOpenWithPicker` icon rendering through `ResolveInfo.loadIcon`.
- The OpenWith chooser now lays handlers out with the reusable `AppResponsiveGrid` (adaptive columns: up to 10 dense desktop columns, 6 on compact) instead of a fixed three-column grid, and shows the file name plus full path in a header row above it. Card content no longer overflows at 1.45x text scale.
- Windows native capabilities now ship as the `flutter_design_windows` Flutter plugin, wired through a path dependency (`flutter_design_windows: path: plugin/flutter_design_windows`) so consumers pick up native chrome, the dynamic island bridge, the OpenWith icon bridge and the shell contract by adding the dependency and following it upstream, without copying the runner. `windows/runner/**` stays on the stock template runner.
- Mirrored the restored files and public Slider overlay into the Flutter skill assets and initialized blank template 25: 82 managed files and 135 ZIP entries, with zero archive drift.
- Current verification: 316 root tests, complete analysis, Kotlin compilation and shared-asset verification, all three platform Release builds, original Android signing, Windows optical checks and fresh Windows/Web/Android Slider runtime checks passed. The reproduced Windows orphan-node defect has zero AXTree errors in drag, keyboard and route-return checks; full UIA/MSAA screen-reader inspection is not claimed. Web retains the Skwasm single-threading and Noto missing-glyph warnings. The template-25 extracted ZIP consumer passed with 334 files checked byte for byte, transitive plugin registration and an untouched fixture. Installed Flutter Skill propagation is complete: 50 components, template 25 and zero drift across 82 managed files. Detailed runtime limits remain in the release evidence.

## 1.4.0+42

- Existing app-owned catalog entries from Pages and Animation are also discoverable from Controls, keeping their canonical classification and full-screen routes.
- Added an independent dropdown demo so `AppAnchoredDropdown` can be exercised on its own, separate from composite page demos.
- `AppResponsiveGrid` gained per-card sizing: each item can declare minimum, preferred and maximum width, explicit height or an aspect ratio, and flex, with state-preserving lazy reflow that keeps mounted card state across relayout. The showcase lets users change article preferred width live.
- Added the matching Compose `AppResponsiveCardGrid` sizing algorithm and shared reflow curve for bounded card collections.
- Standard-template updates now compare stored upstream contents with project files, preserving custom native runners, deleted files and dependency overrides as explicit forks. Older projects bootstrap from the previous release archive or supplied baseline; new templates include ownership records.

## 1.3.4+41

- Adopted the same MIT `liquid_glass_widgets` 1.11.0 that Han1mePlus uses: `AppLiquidGlassPage` is now a thin adapter over the upstream `GlassPage`, and `AppLiquidGlassBottomBar` is a thin adapter over the upstream `GlassTabBar.bottom`, so glass rendering, interaction, keyboard and accessibility behavior keep updating with the upstream package instead of a local fork.
- `AppTheme` now sets one global `SwitchThemeData` thumb icon: every standard settings-page switch shows `check_rounded` when selected and `close_rounded` when unselected. Only the thumb icon is themed; track/thumb colors, disabled semantics and the toggle animation stay owned by Flutter.
- `AppAdaptiveNavigationBar` gained the newest navigation behavior: the desktop sidebar indicator is directly manipulable by mouse drag, long press and mouse wheel, enlarges while held, springs back to the destination on release, and the mobile bottom bar hands over to the rail by rotating around the shared bottom-left corner while one page tree stays mounted.
- `AppCategoryBar` gained the newest category-bar behavior: the selected underline is directly manipulable by mouse drag and long press with elastic edge interpolation, wheel stepping advances one category per 24dp, and the final geometry is handed back to the stock Material `TabBar` indicator driven by the same `TabController`.
- Verification: the two bindings are byte-identical to their declared MIT license terms (`androidx`-free Dart package `liquid_glass_widgets: 1.11.0`), and the initialized blank template, the Flutter skill assets, the Kotlin reference rules and the standard-template manifest are synchronized to template version 22 / release tag `v1.3.4`.

## 1.3.3+40

- Real liquid glass: the Flutter navigation now uses upstream `liquid_glass_easy: 4.3.4`, and the Kotlin counterpart uses upstream `io.github.kyant0:backdrop:1.0.6`. The former custom gradient-only glass surfaces are removed; the selected pill stays an ordinary Material surface.
- `AppLiquidGlassPage` mounts the page background once and keeps it alive, so the glass navigation reads a persistent page background instead of recreating the shader or capture stack on every page.
- Added the full-screen liquid-glass showcase under the Pages catalog, and `tools/update_standard_template.ps1` updates the declared `liquid_glass_easy` dependency in initialized projects without replacing business dependencies, assets, comments, or project identity.
- Verification: Windows optical validation is available (Impeller shader backdrop plus native window captures, with the capture limited to the test window on the primary display). Android optical runtime validation remains pending because no selected MuMu emulator was connected.

## 1.3.2+39

- Added the public `AppCircularCapacityIndicator`: a usage-only Material 3 arc with no background track, centered percentage, tiered primary/secondary/tertiary color, and smooth value changes with reduced-motion support.
- Updated `AppAdaptiveActionMenu` to use the Material surface-container hierarchy, surface tint, and a stronger outline, and expanded the interactive showcase with creation, organization, sharing, and destructive actions.
- Added the public `AppPagedProjectList<T>` with a configurable fixed page size, responsive columns, first/previous/next/last controls, and current/total page reporting.
- Replaced the Flutter Web FastStart shell spinner with a Material-colored rotating wave indicator and matching light/dark loading text, including a reduced-motion fallback.

## 1.3.1+38

- Rebuilt `AppAnchoredDropdown` as a seamless card morph: the trigger card now grows in place while keeping the same origin, exact width, and micro corner radius, instead of mounting a separate menu surface.
- The trigger card hides only while the morph card covers its rectangle, so trigger and menu share one surface color, one 1dp `outlineVariant` border, and an elevation ramp from 0dp to the final elevation without a visible seam.
- The selected row keeps the trigger card rectangle and starts as the resting trigger card: its highlight, label color, weight, and check icon ramp with the morph progress while the rows above and below stagger in by distance from the selection.
- Menu fitting respects real window bounds while preserving the selected row's trigger-screen rect, and the Kotlin `AppAnchoredDropdown` / `AppFilePicker` assets carry the same trigger-card and morph contract.

## 1.3.1+37

- Restored the wide settings detail pane's 24dp corners and opaque Material surface, so its shape remains visible with Acrylic enabled. The pane still paints from y=0 beneath the transparent caption.
- Replaced every shared component-test AppBar and the independent detail header with AppPageHeader, inheriting the page background while retaining Scaffold FAB and bottom-navigation slots.
- Added the public AppWindowsBackdropController: native material stays armed during the 240ms background fade-out, then releases after opacity reaches 1. Enabling arms native material before fading the opaque background away.
- Quick reversals keep current progress; an in-flight native release keeps the cover opaque until re-enable is confirmed. Rejected or inactive composition stays opaque; reduced motion settles immediately.
- AppAcrylicMaterial publishes a shared animation to participating paint layers. Material hue and opaque content stay stable. The showcase and blank template consume the same controller.

- Split handles reset to 4dp after route return; stationary pointer re-entry and restored focus stay idle. Only handled adjustment keys activate keyboard feedback.
- Resizable standard and sidebar master/detail panes now support actual 1:6 through 6:1 ratios. Settings preserve committed widths and use a public narrow-content viewport. Flutter assets, templates and Kotlin split-handle contracts are synchronized.

## 1.3.0+35

- Moved the standard settings page 2 into the “Pages” showcase area. It uses a first-level category bar, fixed save and restore-default actions, divider-free sections, and a highlighted section title.
- Reorganized the showcase so the control catalog only keeps real controls; page-level and animation demos live in their own card grids, and all top-level catalogs share the same responsive card presentation.
- Added the “Plugins / Solutions” area with cards and detail pages for Acrylic/Mica, the custom desktop title bar, Windows fonts and DPI, Material surface hierarchy, dynamic color, mobile Web gestures, Web FastStart, liquid glass, and standard-template propagation.
- Added the reusable `AppSettingsPage`, `AppSettingsCategory`, and `AppSettingsSection` package APIs, mirrored them into the Flutter skill assets and initialized template, and synchronized the Kotlin Design showcase.

## 1.2.10+35

- Fixed `AppAnchoredDropdown` so its menu surface is always exactly the same width as its trigger; the removed `minWidth` escape hatch could let the right edge drift past the trigger and break in-place alignment.
- Removed the same `minWidth` escape hatch from the Kotlin `AppAnchoredDropdown` and from both file-picker dropdowns, and gave the compact root-location trigger an explicit 180dp anchored width so its menu stays readable without widening the surface.
- Kept the 3dp micro corner radius capped at 4dp and preserved the owned fade-expand open/close motion.

## 1.2.9+34

- Corrected the 1.2.7 navigation regression: background layout again fills the window from y=0, and caption-safe content uses MediaQuery/SafeArea. Pane backgrounds paint through the transparent caption overlay without clipping or moving the Navigator. Desktop navigation retains its Material hierarchy surface; wide settings panes extend to y=0 with square top corners.
- Added working public ratio-handle wiring to both standard and sidebar master/detail showcase pages. AppSidebarMasterDetailLayout now exposes controlled width, bounds, and resize callbacks through the reusable package.
- Pointer release now returns the split handle to its 4dp idle width even with the mouse still over it and traditional desktop focus enabled. Actual keyboard input restores the keyboard highlight. Kotlin's shared split-handle feedback follows the same release/hover distinction.

## 1.2.8+33

- Added the public `AppAnchoredDropdown` and `AppDropdownItem` APIs for app-owned anchored selection menus.
- Replaced the file picker filter and root-location `DropdownButton`/`PopupMenuButton` controls with `AppAnchoredDropdown` in both Flutter and Kotlin.
- Added `AppFadeExpandTransition`, a reusable downward expand/fade-in and fade-out/collapse transition used by the dropdown overlay.
- Kept the menu left edge and width aligned in place with its trigger, with a 4dp vertical gap and a 3dp micro corner radius capped at 4dp.

## 1.2.7+32

- Windows caption background is now owned globally by WindowChrome. All component showcase Scaffolds, AppBars, navigation surfaces and route transitions start in a clipped content viewport below the caption, so switching components cannot paint a second Material surface tier in the title bar. The shell consumes the top inset once.
- Independent routes share the existing acrylic root throughout their transition. Removed the opaque underlay that only disappeared after 260ms and made acrylic look as if it loaded separately on every page. Navigation neither recreates the root nor re-enables the native material or reads the wallpaper.
- Regression coverage includes five real full-page showcase components, pixel checks with acrylic on/off across push/pop, and root-identity/native-call checks during page travel. Runtime, package assets and initialized-template mirrors carry the same shell and transition code.
## 1.2.6+31

- Fixed the split ratio handle so letting go of the drag shrinks the bar back to its resting shape instead of leaving it pinned wide. A pointer drag still keeps the handle keyboard reachable, but only keyboard-driven focus now keeps the highlight, and hovering shows a lighter bar than an active grab.
- Added a regression test that releases the drag with the cursor still resting on the handle and asserts the bar returns to the hover and idle widths.

## 1.2.5+30

- Material hierarchy colours now follow the injected OS/brand palette verbatim: `surface` and its container tiers match the Android/Kotlin Material 3 hierarchy, and seeded colours stay reserved for selection, buttons and emphasis instead of tinting every surface tier.
- Acrylic is owned by the platform again: the window root hands the whole window to the compositor material (`ExtendFrameIntoClientArea` margins `{0, 0, 1, 0}`), the 32dp title bar is a transparent overlay without a second tonal band, and the window-level fallback paints `colorScheme.surface` whenever the material is not armed.
- Material scope is now a single inherited contract (`AppAcrylicMaterial` / `AppAcrylicSurface`): only the window background, the navigation surfaces and the title bar may paint nothing; dialogs, cards, buttons, text fields, floating layers and pushed pages stay opaque.
- Adaptive navigation reads the hierarchy tokens (`navigationSurface` / `navigationOutline`) directly instead of re-deriving alpha from the material state, so navigation level colours match the shared Kotlin baseline.
- Added the package-owned `AppMasterDetailPageRoute` and `AppVerticalSplitRatioHandle`: master list to detail keeps the detail surface inside the moving animation subtree, and the split handle ships hover/focus/drag states, 1:1 dragging, 20% over-drag damping, a 24dp clamp and spring return.
- Made the desktop navigation sidebar resizable through the same handle: dragging the sidebar edge resizes it live between 196dp and 320dp while the content area keeps at least 360dp, and a double-click or keyboard activation returns to the default width.
- Independent page transitions resolve their underlay from the route's own animation and skip offstage routes, so a freshly pushed page never paints a transparent first frame.
- Web device class is resolved from the browser user agent through a narrow `dart:js_interop` adapter: desktop user agents get the desktop navigation plus desktop density, mobile/tablet user agents keep the touch layout.
- Synchronized Kotlin Design, the reusable skill assets, and the `initialized-blank-flutter` template (template version 11) with the new public exports, manifest entries and regenerated template archive.

## 1.2.4+29

- Added the package-owned `AppWavyProgressIndicator.linear` and `.circular` controls with determinate/indeterminate states, RTL-aware linear geometry, accessibility progress values, and reduced-motion behavior while Flutter Material 3 Expressive wavy progress remains unimplemented upstream.
- Reworked `AppLiquidGlassBottomBar` from a single blurred pill into layered translucent glass with continuous specular rims, a separately blurred moving selection lens, high-contrast tuning, selection semantics, and reduced-motion-safe retargeting.
- Added the wavy progress control to the showcase, public barrel, component index, reusable Flutter skill assets, initialized template manifest, and package verification coverage.
- Synchronized Kotlin Design with thin `AppLinearWavyProgressIndicator` / `AppCircularWavyProgressIndicator` wrappers that delegate to official Compose Material 3 Expressive wavy progress primitives instead of custom drawing, plus an application-owned `AppLiquidGlassBottomBar` fallback that keeps the same layered-glass navigation contract without claiming a platform primitive.

## 1.2.3+28

- Adopted the injected OS dynamic palette verbatim in `AppTheme.create`: no seed re-derivation and no second alpha pass, so `surface` and its container tiers match the Android/Kotlin Material 3 hierarchy while seeded colors stay reserved for selection, buttons, and emphasis.
- Painted the desktop material in Flutter because the Windows embedder composites the view opaquely and DWM Mica/Acrylic can never show through: the runner exposes the active wallpaper path, and the app decodes it once (320px wide), blurs, and covers the root under the shell's translucent surfaces.
- Scoped the material to the root background, the navigation bars, and the 32dp title bar: `micaSurface .42`, `acrylicOverlay .58`, `navigationSurface .72`, a transparent scaffold, and a transparent title-bar overlay that lets the background run to y=0 without adding a second tonal band.
- Kept every content surface opaque: dialogs, menus, cards, buttons, text fields, floating layers, and pushed pages use `surface`/`surfaceContainerHigh` and never share the material alpha.
- Fixed the native backdrop order to clear the accent policy, extend the DWM frame to the whole window, suppress the caption colour, then request `DWMWA_SYSTEMBACKDROP_TYPE` Acrylic/Mica, falling back to the accent brush only when both are refused.
- Marked the reusable template as `initialized-blank-flutter@8` and added `windows_backdrop_material.dart` to the auto-update manifest, the packaged template archive, and the skill references.
- Forward-fixed two stale existing tests: the adaptive navigation golden is re-based on the current sidebar contract, and the master-detail catalog test now mounts the page through the real pushed route.

## 1.2.2+27

- Reworked detachable tabs/windows into a two-phase ownership transaction with target reservation, pending-host open, source removal, attach/rollback, close veto, unsaved-data/dispose guarantees, deterministic duplicate-id/reorder handling, async drag failure results, and shared 720x560dp minimum-window enforcement.
- Removed the legacy title-bar DWM glass fallback and stopped hot activate/resize/DPI messages from reapplying the system backdrop, eliminating the observed Windows Acrylic flash path.
- Made sidebar and navigation indicator retargeting use bounded interruptible cubic motion with no retained spring velocity or endpoint overshoot.
- Kept the shared Flutter/Kotlin adaptive navigation, opaque Acrylic overlays, Material hierarchy, DPI/font fallback, detachable sessions, motion package, and animation skill reference on the same release baseline.

## 1.2.1+26


- Added the public `AppTabbedWorkspaceController` contract that coordinates tab order and selection with stable detachable-session identities across host-owned windows.
- Kept declared Flutter Design rule assets in the package archive while excluding duplicate component/template sources.

## 1.2.0+25

- Added the stable `package:flutter_design/flutter_design.dart` public barrel, independent consumer smoke, package CI gate, and detach/reattach session contract.
- Added a shared motion system (`AppMotionSpec`, `AppMotionController`, `MorphProgress`) with interruptible spring retargeting, reduced-motion handling, long-frame clamping, fixed-step integration, and eight reusable scene families.
- Added auditable animation-design guidance with pinned MIT provenance for `emilkowalski/skills`; no third-party implementation code is vendored.
- Reworked adaptive navigation into one shared sidebar/bottom-bar state model with orientation switching, persistent destination state, landscape header/quick capsule, icon+title destinations, and curved moving selection indicator.
- Added Windows system backdrop integration with opaque dialog/menu tonal surfaces, transparent title-bar/root composition, high-contrast/remote/composition fallback, and native backdrop state synchronization.
- Added Material surface hierarchy tests, Windows 125%/150% DPI and Chinese font-fallback coverage, and Android fixed-landscape regression coverage.
- Unified MCP and CLI automation contracts and bounded Flutter test-host recovery.

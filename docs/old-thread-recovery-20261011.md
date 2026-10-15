# 旧线程遗漏恢复审计（2026-10-11）

## 当前状态更新（2026-10-13）

下面保留原审计过程；涉及旧门禁或旧裁定的条目以本节和当前交付证据为准。

- 用户新增的转交目标取代 E2 的旧“不恢复”裁定。`FlutterDesign_MCP_Skill_Transfer.md` 已恢复并完成 MCP、Skill、原生插件接入及独立 ZIP 消费验收说明；MCP 2.1.0 实际配置共 22 个工具，真实 DTD 资源读取通过。
- 原生能力已由传递插件依赖自动注册。独立消费者实测 7 个打开方式、5 个成功解码且包含 alpha 的图标，夹具未修改；当前模板 25 本地 ZIP 的 334 个文件逐字节一致，实际解压消费者门通过。安装 Skill 也已同步到 50 个组件、模板 25、82 个受管文件零漂移。
- 当前根测试 316 项、完整分析、模板 25（82 个受管文件、135 个 ZIP 条目、零漂移）、Kotlin 编译及共享资产验证已有 PASS 证据。Windows、Web Wasm 和 Android 三 ABI Release 构建均完成，Android 原项目签名 v2/v3 验证通过。
- Windows 已实际验收共享亚克力、统一透明标题、导航及设置 pane 背景延伸、圆角不透明内容、比例极限和松手/返回细条、Toast、桌面贴顶弹窗、液态玻璃 Shader，以及真实应用图标的自绘打开方式。Android 最终 4043 APK 的横竖屏、尺寸网格、设置页面 2、分类栏、保存 Toast 和移动弹窗已操作验收；旋转设置和原模拟器停机状态已恢复。
- Web 首帧焦点及无条件创建原生临时文件的问题已前向修复，当前 Wasm Release 在新浏览器会话实测首帧、网格滑块鼠标/键盘、返回、设置及桌面确认弹窗通过，0 errors；Skwasm 单线程与 Noto 缺字警告仍在。
- Windows 原生 AXTree 更新错误已定位到 Flutter 官方 Slider portal 的孤立增量节点；公共 `AppSliderOverlay` 复用上游 `Overlay.wrap` 修复，当前包回归和实际拖动、键盘、返回均通过，0 AXTree 错误。UIA/MSAA 的完整读屏检查仍有限制。
- 全部现有本地分支及远程 main、runtime-foundation 的已提交历史均为当前交付树祖先（`.tmp/branch-integration-current-20261013.json`）；主树其他线程的未提交修改仍单独保留。新 ZIP 和最新 Android 网格/媒体滑块运行门已补验通过。v1.4.1 的正式发布状态以 GitHub Release 为准；API 429 与 Windows Explorer 黑屏是独立目标，不能据此文宣称整体完成。

## 背景与范围

- 权威工作树（本次改动落点）：`D:\vibecoding\project\flutter-design\verification\nav-motion-rebased`
- 来源主树（只读参考，旧线程产物）：`D:\vibecoding\project\flutter-design`
- 审计对象：`lib/**` 的 Dart 源码差异，以及 Windows runner、Kotlin 资产、模板/技能镜像、文档与测试中与本次恢复相关的遗漏项。

旧线程在主树上完成了导航动效、材质门、侧栏/详情内容面、液态玻璃与响应式网格等重构，但 rebase 到 `nav-motion-rebased` 时丢失了若干与"全局反馈 + 原生桥"相关的文件。本文记录全部差异的归因与当前状态，避免后续把有意保留的新版实现误当成遗漏回退。

## 差异统计

`git diff --no-index` 比较两棵树 `lib/` 的结果：

- 32 个 Dart 路径进入本次恢复审计；
- 22 个仍与主树不同（A 类恢复后的残留差异 + B 类有意保留的新版实现）；
- 7 个已恢复到与主树逐字节一致；
- 3 个为新增文件（Web 展示服务）；
- 规模：`22 files changed, 1620 insertions(+), 1135 deletions(-)`。

## A. 本次恢复的内容

### A1 全局 Toast scope 与生命周期（`lib/src/app.dart`）

- `AppToastController _toastController` 与 `AppLifecycleListener _appLifecycleListener` 恢复；`onExitRequested` 先 `AppWebShowcaseServer.stop()` 再 `AppExitResponse.exit`。
- 层级：`AppToastScope` 在 shell 之外、Navigator 之上，所有 route 共享同一个反馈控制器；`AppToastHost` 在 shell 的 `child` 之内，继承 `WindowChrome` 的标题栏 inset，topRight toast 不会盖住自绘标题栏。
- `dispose` 顺序：`_appLifecycleListener` → `_toastController` → backdrop。
- 保留 rebase 后的全部现有接线：`nativeMaterialVisible` / `materialAnimation` / `nativeActive` / `progress` / 动态色。
- 证据：`test/root_toast_scope_test.dart`（scope 是 shell 的 ancestor、host 在 shell 内且是 Navigator 的 ancestor、topRight toast top ≥ caption inset）。

### A2 Web 展示服务（`lib/main.dart` + 3 个新文件 + barrel）

- `lib/main.dart` 恢复为 `runFlutterDesignFastStartApp(app: const LumaShowcaseApp(), nativeSetup: () => AppWebShowcaseServer.start())`。
- 新增 `lib/src/shared/platform/app_web_showcase_server.dart`（conditional export）、`_io.dart`（loopback 静态服务：MIME、缓存、`no-sniff`、路径穿越防护、route fallback、`_resolveWebRoot`）、`_stub.dart`。
- `lib/flutter_design.dart` barrel 增加 `export 'src/shared/platform/app_web_showcase_server.dart';`。
- 证据：`test/app_web_showcase_server_test.dart`（loopback MIME、编码后的 Windows 路径穿越被拒、`stop` 释放端口）。

### A3 OpenWith 图标（Dart + Kotlin + native bridge）

- `lib/src/shared/platform/app_open_with_platform.dart`：恢复 `AppOpenWithIcon`、`AppOpenWithEntry.icon`、`fromPlatformMessage` 的图标校验。
- `lib/src/shared/widgets/app_open_with.dart`：定向移植（不整体回退），保留当前树较新的 `AppResponsiveGrid` / `showAppMaterialDialog` 调用面；新增 `_AppOpenWithIconView`（`ui.decodeImageFromPixels` + generation 防串扰 + `RawImage`，无图标时回退 `CircleAvatar`）；错误反馈回到 `AppToastScope.maybeOf(context)?.show(...)`。
- `windows/runner/open_with_bridge.cpp`：真实图标提取（`SHLoadIndirectString` 解 `@{}`、`SHDefExtractIconW` → `ExtractIconExW` 回退、`CreateDIBSection` + `DrawIconEx`、BGRA→RGBA、无 alpha 时补 255）。
- `windows/runner/CMakeLists.txt`：链接 `shlwapi.lib`。
- `artifacts/kotlin-app-design/assets/widgets/AppOpenWithPicker.kt`：恢复 `icon: ImageBitmap?`、`ResolveInfo.loadIcon` 解码与 ListItem 真图标渲染。
- Android：`android/app/src/main/kotlin/cc/nekobyran/flutter_design/MainActivity.kt` 恢复 `queryOpenWithHandlers` 的 `List<Map<String, Any?>>` 与 `loadOpenWithIcon`（40dp × density 的 RGBA 位图），模板 `com/example/initialized_blank_flutter/MainActivity.kt` 同步同一函数（包名各自保留）。两文件与主树逐字节一致。
- 证据（单元）：`test/open_with_control_test.dart`。证据（原生）：`integration_test/open_with_native_test.dart` + `command/Test-OpenWithNative.ps1`，Windows 实测 `platform=windows handlers=7 decodedIcons=5 iconsWithAlpha=5 visibleAlphaPixels=9010`，evidence 目录 `build/native-open-with-runtime-20261011050239/evidence`。同一测试在 Android 上使用任务自有的 1x1 PNG fixture（真实 image handler），evidence 写入 `Directory.systemTemp` 并把计数打到 console；Android 结论必须由设备实跑得出，不能由 Windows 推断。

### A4 其他已恢复到与主树一致的文件

`lib/main.dart`、`lib/flutter_design.dart`、`lib/src/shared/platform/app_open_with_platform.dart`、`lib/src/shared/widgets/app_toast.dart`、`app_seamless_card.dart`、`app_material_dialog.dart`、`lib/src/pages/pages/pages_page.dart`。

后四项由材质门/演示反馈线程（C）补齐：`AppToastScope` 落在 `app_toast.dart`，三处演示 SnackBar 改走 `AppToastScope`。

### A5 OpenWith 图标栅格与文件头遗漏（C 已完成，2026-10-11）

- 现象（已修复）：交付树 `app_open_with.dart` 原为固定 3 列 `GridView.builder`（`SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3)`），且选择器缺少文件名与完整路径的文件头行，与"图标栅格走可复用 `AppResponsiveGrid` 自适应列宽 + 文件头"的既有明确要求不符。
- 归因：A3 的定向移植只搬了图标解码与渲染链路，保留了当时的 3 列栅格；随后把静态测试放宽为接受 `GridView` 也属错误迁移，等于把偏差写进了断言。
- 处理（C，已完成）：恢复可复用 `AppResponsiveGrid`（`minItemWidth` / `maxItemWidth` / `maxColumns`：desktop 密集最多 10 列、compact 最多 6 列）与 `required String filePath` + 文件名/完整路径 header + Divider；保留真实 36px `_AppOpenWithIconView` + label + detail + `onTap → pop(handler)`；并修掉卡片溢出——label/detail 改 `Flexible(flex 5/2)`、`itemExtent` 112/118 → 128/132。
- 证据：`D:\vibecoding\project\flutter-design\verification\open-with-grid-restore-20261011\restore-result.json`。要点：六份文件（main / delivery 各含 `lib`、`assets`、模板镜像）逐字节一致，13349 B、LF；`desktopMaxWidth 1180`；`dart analyze lib+test` → `No issues found`；main `open_with_control_test` 4 项通过、`self_drawn_file_chooser_contract_test` 通过（断言 `AppResponsiveGrid`）；delivery `open_with_control_test` 4 项通过；1.0x 与 1.45x 文本缩放下均无 RenderFlex 溢出（修复前分别溢出 10 px / 35 px）。调用点只有 `AppMoreWaysToOpenButton._showAndOpen` 传 `filePath: widget.path`，没有兼容包装。
- 边界：**源码/测试绿不等于原生构建绿**。C 自己记录的 gap 是——Windows 原生需重建才能验证桌面弹窗（含本文件的桌面呈现）、main `package_asset_parity_test` 仍红在 13 组既有 mirror 漂移（与本次无关）、模板内 widget 测试需要模板工程内先 `pub get`。
- 影响：本条修复使得此前取得的定向 `flutter analyze`、Windows 构建产物、模板 FinalSync 与 Android/Web 产物全部过期（见 D1 与风险 5）；这些门必须在新源码上重跑，不能用旧构建替代。

## B. 有意保留的新版实现（禁止回退到主树）

| 文件 | 新版内容 | 回退风险 |
|---|---|---|
| `lib/src/motion/app_motion.dart` | 仅注释措辞差异（"native desktop material" → "native material"） | 无 |
| `lib/src/theme/app_theme.dart` | 根 `ThemeData(...)` 不再传 `platform: resolvedPlatform`（`AppTheme.create` 的 `platform` 形参仍在，用于桌面密度与 typography 分支）；新增 `switchTheme` 的 check/close `thumbIcon` | 回退会丢设置页开关图标，并让根 `ThemeData` 重新绑定平台参数 |
| `lib/src/shared/window_chrome.dart` | **本条归为 prior（已被 E3 纠正）**：原先记的"去掉 `chromeChannel` + `_chromeInitialized` + `_initializeWindowsChrome` 的 initialize 防御分支、直接挂 handler"属内联 runner 桥时期的状态。插件恢复后当前实现重新走 `app/windows_chrome` 的 `initialize`（`WindowsChromeContract.chromeChannel` + `_initializeWindowsChrome()`），该方法由 `plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp` 提供；契约测试"Windows chrome initializes the native plugin once"已在 22:50 契约组中通过 | 回退会把原生 initialize 协议从 plugin 移掉 |
| `lib/src/shared/widgets/app_responsive_grid.dart` | `AppResponsiveGridLayout` 由 typedef 变 class（`itemRects` / `rowStarts`），新增 `AppResponsiveGridItemSizing` | 回退会破坏混合尺寸卡片布局与其调用方 |
| `lib/src/shared/widgets/app_anchored_dropdown.dart` | trigger 卡与菜单共用 `surfaceColor`；`_updateTriggerGeometry` / `_overlayVisible` / `_triggerHeight`；菜单边界按屏幕适配 | 回退会丢 trigger 高度跟踪与屏幕内收敛 |
| `lib/src/shared/widgets/app_fade_expand_transition.dart` | 新增 `AppCardMorphRevealTransition`（duration / reverseDuration / elevation / borderRadius / maintainState / animateOnMount） | 回退会丢卡片形变转场组件 |
| `lib/src/shared/widgets/app_file_picker.dart` | 精简实现（去掉本地路径/文件名辅助） | 无功能损失，回退反而带回重复工具函数 |
| `lib/src/shared/widgets/app_liquid_glass_bottom_bar.dart` | 改为复用 MIT `liquid_glass_widgets` 的 `GlassTabBar.bottom`；新增 `AppLiquidGlassPage` 常驻真实页面作为玻璃采样底景；删除本地 `_GlassBody` / `_SelectedGlassLens` / `blurSigma` | 回退会丢真实采样底景，玻璃观感退化 |
| `lib/src/shared/widgets/adaptive_master_detail_layout.dart` | 新增 `AppMasterDetailContentViewport`；detail 默认 `surfaceContainerLow`；去掉 `masterMinWidth` / `masterMaxWidth` | 回退会丢内容视口组件与新的内容面语义 |
| `lib/src/shared/widgets/app_sidebar_layout.dart` | 侧栏默认 `surfaceContainerLow`、内容默认 `surface`，不再读取亚克力可见性 | 回退会让内容面重新透明 |
| `lib/src/shared/widgets/app_sidebar_master_detail_layout.dart` | 宽侧栏 `surfaceContainerLow`、detail `surface`，不再读亚克力 | 同上 |
| `lib/src/shared/widgets/app_acrylic_material.dart` | 注释收敛：只有窗口根、主页面 underlay、导航可用亚克力，次级/上下文面保持不透明 | 回退会重新把对话框、卡片列为可用面 |
| `lib/src/shared/widgets/app_vertical_split_ratio_handle.dart` | `minRatio = 1/7`、`maxRatio = 6/7`；route current/hover 抑制；只响应方向键与 Home/End | 回退会丢路由切换时的悬停抑制与按键收敛 |
| `lib/src/tooling/web_faststart_template.dart` | 去掉 viewport / touch-action 覆盖 | 回退会重新引入与新版模板冲突的注入 |
| `lib/src/pages/animation/animation_page.dart` | 目录标签文案（"灵动岛实时预览"） | 仅文案 |
| `lib/src/pages/catalog/control_catalog.dart` | 目录标题/描述更新（智能卡片布局 · AppResponsiveGrid、自有弹出 · AppMaterialDialog 等） | 仅文案 |
| `lib/src/pages/catalog/control_catalog_page.dart` | controls 区域合并 `controlCatalog` 条目 | 回退会丢控件目录并集 |
| `lib/src/pages/catalog/control_test_page.dart` | demo 重写：`AppResponsiveGridItemSizing`、`_ResponsiveGridDemo` 改 Stateful、`_openWithDemoPath` 改 `initState` 懒加载、`AppToastScope` / `AppToastHost` | 回退会丢新网格 demo 与 toast 接线 |
| `lib/src/pages/settings/settings_page.dart` | 使用 `AppMasterDetailContentViewport` | 回退会丢设置页内容视口 |
| `lib/src/pages/plugins/plugins_page.dart` | **路径归属归为 prior（已被 E3 纠正）**：`solutionCatalog` 的 Windows 原生条目现指 `plugin/flutter_design_windows/windows/**`（plugin cpp / chrome host / shell contract / window_chrome.dart / windows_app_shell.dart），Acrylic 条目里残留的 `windows/runner/win32_window.cpp` 已改指 plugin 的 `window_chrome_host.cpp`；液态玻璃条目保持 `liquid_glass_widgets 1.11.0` | 回退会重新指向 stock runner，把已迁移到 plugin 的材质/顶栏实现说成 runner 内联 |

## C. 非 Dart 的遗漏与镜像

| 位置 | 状态 |
|---|---|
| `plugin/flutter_design_windows/windows/open_with_bridge.cpp`、`windows/runner/CMakeLists.txt` | 已按插件架构恢复（A3/E3）；runner 回到 stock5，不再内联桥 |
| `artifacts/kotlin-app-design/assets/widgets/AppOpenWithPicker.kt` | 已恢复（A3） |
| `skill-package/flutter-app-design/assets/**` 的 7 个 mirror | 已同步（OpenWith 两件、CMakeLists、3 个 web 展示服务文件），逐字节一致 |
| `templates/initialized_blank_flutter/` 的 7 个 target | 已同步（OpenWith 两件、CMakeLists、3 个 web 展示服务文件），逐字节一致；桥移入模板内 plugin |
| `standard_template_manifest.json` / `.flutter-app-design-template-ownership.json` / `initialized_blank_flutter.zip` | **历史 73 files / 126 entries 与未删桥的 81/139 均已闭环**。模板闭环 pass 中：验证并移除 assets 和模板 runner 中 5 个已迁移且无 include/CMake 调用点的旧桥文件（`dynamic_island_message_bridge.{cpp,h}`、`open_with_bridge.{cpp,h}`、`windows_shell_contract.h`），保留 stock runner5 与 canonical plugin14（manifest 13 条 + 本地 `pubspec.lock`）；模板 `pubspec.yaml` 保持非 NUL 4283 字节与 `flutter_design_windows: {path: plugin/flutter_design_windows}`；实跑 `Sync-StandardTemplate.ps1` 产出 `STANDARD_TEMPLATE_SYNC_PASS=version24; files=81; ownership=content-baseline; zip_entries=134; zip_excluded=161; zip_drift=0; zip_forbidden=0`（ZIP 134 entries，精确排除 SDK 缓存/symlinks/signing secrets）；`Test-StandardTemplateOwnership.ps1` 39 项断言全部 PASS；`package_asset_parity_test` 强 stock5 与插件契约测试全部 PASS |

## D. 验证证据

| 检查 | 结果 |
|---|---|
| `flutter analyze` | `No issues found! (ran in 75.9s)` |
| `flutter test test/root_toast_scope_test.dart test/open_with_control_test.dart test/app_web_showcase_server_test.dart` | `All tests passed!`（6 项） |
| `command/Test-OpenWithNative.ps1`（真实 Windows 桥） | PASS，`platform=windows handlers=7 decodedIcons=5 iconsWithAlpha=5 visibleAlphaPixels=9010`，evidence `build/native-open-with-runtime-20261011050239/evidence` |
| mirror 逐字节比对 | 14 组全部 `SAME`（assets 7 组 + 模板 7 组） |
| Kotlin 资产 | 根已跑 verify PASS（31 requiredFiles / 23 widgetSources），日志 `.tmp/recovery-kotlin-verify.log` |

### D1 当前门状态（2026-10-11 前向更新）

上表是恢复阶段的原始证据，保留历史归因；下表是本轮实际取得的状态。未取得证据的门不记为通过。

| 检查 | 状态与证据 |
|---|---|
| 根 `flutter analyze`（定向） | **pending（最终门）**：恢复阶段曾 PASS（`No issues found! (ran in 258.2s)`，`.tmp/recovery-final-analyze.log`），但该次针对的是 A5 栅格/文件头修复与 E3 plugin 恢复前的源码；须按冻结源码重跑，旧结论只能记为先前恢复 pass |
| 根测试套件 | **先前 pass，现已过期**：曾 `All tests passed!` 307 项（`.tmp/recovery-final-root-tests.log`；口径：**包含** `test/skill_index_test.dart` 两项，日志 330-332 行，只**排除** `test/package_asset_parity_test.dart` 2 项，不得表述为根套件全绿 309）。E3 的 native 插件恢复改动了源码与 Windows 相关测试，主 full suite 及匹配的 Windows 测试必须在新源码上重跑，旧结果不能替代 |
| 模板 FinalSync | **PASS（模板闭环 pass）**：移除 5 个旧 runner 桥文件后重新执行 `Sync-StandardTemplate.ps1`，产出 `STANDARD_TEMPLATE_SYNC_PASS=version24; files=81; ownership=content-baseline; zip_entries=134; zip_excluded=161; zip_drift=0; zip_forbidden=0`；manifest81 与 template24 对齐，runner 保持 stock5，ZIP 134 entries 精确镜像模板目录且无生成缓存/symlinks/signing secrets；模板 `pubspec.yaml` 经前向重建保持 4283 字节与合法 path 依赖；`Test-StandardTemplateOwnership.ps1` 39 项断言通过；`package_asset_parity_test.dart` 全绿（2/2 passed） |
| Windows 构建 | **pending（最终门）**：恢复阶段曾 PASS（仅构建）——`build/windows/x64/runner/Release/flutter_design.exe` 183808 B，05:56:05，构建 579.0s，`.tmp/recovery-final-windows-build.log`；该 exe 来自 A5 栅格修复前源码，须在 C freeze 后重建，exe 启动与桌面光学仍未验收 |
| Android release 运行时（OpenWith 链路） | PASS（非交付件）：真实设备 probe `handlers=1 iconsReturned=1 decodedIcons=1 iconsWithAlpha=1 visibleAlphaPixels=4885 lengthMismatches=0 decodeFailures=0 iconSizes=70x70 passed=true`，`.tmp/recovery-android-probe-runtime-20261011.log`、设备原始日志 `.tmp/recovery-android-probe-logcat.log`；这是本任务 probe，只覆盖图标查询/解码 channel，不是最终交付 APK。版本码语义：Flutter 官方 `FlutterPlugin.kt:673` 的 split-per-abi `output.versionCodeOverride = abiVersionCode * 1000 + base`，故 base 43 的 x86_64 split 产物 aapt 解析为 4043；最终 split 构建保持 base 43、不额外加 build-number 4043，普通 MuMu 安装 x86_64 split 即 4043，可直接覆盖版本码 43 的 probe 安装，canonical recipe 无需改动 |
| 仍无证据（不记通过） | E3 plugin 恢复后的 Windows / consumer / package / template 全部重跑（`windowsReleaseBuild`、`windowsReleaseLaunch`、`windowsOptical`、`openWithNative`、`packageAssetParity`、`packageTests`、`packageGate`、`kotlinCompile`、`templateSync`）；`package_asset_parity_test` 修复后重跑；D 重新 Sync 后的 index 刷新（刷新新增 SnackBar 数据，非补跑）；Kotlin 设置页 2 与一级分类集成的编译与验证（等 K 报告）；Android 最终 3 ABI main APK 与签名、Android 运行 QA（等 root 授予 AndroidReady 窗口）；Windows exe 启动、Web smoke、无遮挡桌面光学复查 |

## E. 补充审计：更新器 / 交接文档 / 原生 plugin / command 差异

### E1 `command/Update-FlutterDesign.ps1` + `.cmd` — 已前向恢复

判断：**有效且未恢复的功能**，不是他人未完成的新工作。它的核心是消费者侧把本地仓库接成 `flutter_design` 路径依赖并升级（`dart pub add --directory <project> flutter_design@{path: <active root>}` + `flutter pub upgrade flutter_design`），与工作树的 Dart package 交付通道一致，与 plugin 模型无关。

恢复内容：

- 两个文件前向恢复（`Update-FlutterDesign.cmd` 逐字节同主树）。
- `pub add` 的 path 改为按 `command/flutter-design-active-source.json` 解析出的 active root，语义与 `command/Invoke-FlutterClient.ps1` 一致；配置存在但解析不到时直接抛错，不静默回退到旧 tree。
- 插件期的 NOTE 改为模板/runner 交付措辞：`Sync-StandardTemplate.ps1` 只重建本仓库模板，消费者用 `tools/update_standard_template.ps1 -ProjectRoot <project>` 传播原生 host，之后仍需完整 Windows 重建。

证据：PowerShell `PARSE_OK`；对 `tool/package_consumer_smoke` 执行 `-DryRun` → `FLUTTER_DESIGN_ROOT=<delivery worktree>`、`No dependencies would change`、`FLUTTER_DESIGN_DRY_RUN=1`。

遗留（已由 E5 前向解决）：本条原先记的"工作树的 `command/Test-FlutterPackage.ps1` 已不再把 updater 打进 package archive"已过期——E5 已把 `Update-FlutterDesign.ps1`、`.cmd` 与服务共用的 `FlutterDesign.ActiveSource.ps1` 重新打进 archive。skill references 仍按 manifest 模型描述模板传播，不再引用该脚本。

### E2 `docs/FlutterDesign_MCP_Skill_Transfer.md` — 不恢复（root 已裁定）

性质：旧线程（task-20260920043030-6100）的 MCP/Skill 交接与计划文档。两棵树都没有任何文件引用它；工作树已有蒸馏版 `docs/flutter-design-mcp.md`。它包含"下一步 MCP 强化"（Resources / Roots / doctor / `flutter_design.components`）和验收清单，属于进行中计划的规划文本，其中 `flutter_design.components` 与工作树当前 contract 相反（见 E4）。

判断（root 裁定）：**不恢复**。它属于被取代的旧计划文档，若要留作交接记录，应按工作树现状改写后再放，否则会把与当前 contract 冲突的验收项带进交付树。

### E3 `plugin/flutter_design_windows/**` — 已按新裁定恢复（2026-10-11 裁定变更）

**裁定变更（root，2026-10-11）**：此前"不回移、视为 1:1 等效迁移"的裁定**不满足** `goal-78236` 的明确要求——Windows 自绘顶栏与其它原生能力必须**插件化**，以 path 依赖一键接入并随上游自动更新，消费者不复制 runner。因此改为**恢复 plugin**：由 `native_plugin_recovery` leaf 审计并移植主树 plugin（已实现），同时保留交付树的新版根/材质/真实图标实现。历史归因：本格原先写的是"被取代的交付架构 + 未来项"，那是旧裁定的表述，已被本条取代。

当前恢复状态（源与依赖已冻结：官方 `pub get` 解析出 `flutter_design_windows 1.4.1`；plugin / chrome / backdrop / chooser / dynamic island 契约组现已在交付树内留证——`plugin-contract-group.log`（22:50:59）`flutter test` 6 个契约文件 → `22 passed, exit 0`，工具链 Flutter 3.47.5 / Dart 3.13.4，明细见下方 E3 证据行；Windows release 构建的树内日志同为真实证据）：

| 项 | 现状 |
|---|---|
| `plugin/flutter_design_windows/**` | 已回到交付树（14 个文件）；`pubspec.yaml` 恢复 `flutter_design_windows: path: plugin/flutter_design_windows` |
| plugin `pubspec.yaml` | `version: 1.4.1`、`publish_to: none`、windows 平台声明 `pluginClass: FlutterDesignWindowsPluginCApi` |
| 原生实现归属 | `open_with_bridge.{cpp,h}`、`dynamic_island_message_bridge.{cpp,h}`、`window_chrome_host.{cpp,h}`（`SetWindowSubclass` + `SetWindowCompositionAttribute`）、`windows_shell_contract.h` 全部在 plugin 内；`windows/runner/**` 回到 stock runner，不再内联桥 |
| 自动注册（裁定变更的直接原因） | 经 Flutter 插件图自动注册原生代码，消费者以 path 依赖接入即得原生，无需复制 runner |
| 保留项 | 交付树的新版根/材质（不透明内容面、桌面弹窗贴 y=0）与 OpenWith 真实图标链路不回退到主树旧版 |
| 22:45 Windows release 构建（树内真实证据） | `BuildWindowsRelease` → `ok=true` / `exitCode=0` / `durationMs≈55.8s`（日志 `.tmp/recovery-plugin-final-windows-build.log`，startedAt 2026-10-11T14:44:46Z = 本地 22:44:46）；产物同批落盘：`build/windows/x64/runner/Release/flutter_design.exe`（92672 B，22:45:41）、`build/windows/x64/runner/Release/flutter_design_windows_plugin.dll`（146944 B，22:45:37）、`windows/x64/runner/Release/data/app.so`（22:45:20）与 `generated_plugin_registrant.obj`（22:45:40）。工具链：Flutter 3.47.5 / Dart 3.13.4、MSVC 14.44.35207、Windows SDK 10.0.26100.0 |
| 原生插件契约组（树内真实证据） | `plugin-contract-group.log`（22:50:59）→ `22 passed, exit 0`，覆盖 plugin host 契约（"Windows plugin owns its native bridges without runner sources"）、chrome initialize、Acrylic 顶栏透明、backdrop activeChanged、dynamic island 平台契约与 self-drawn chooser；Android 侧 `GeneratedPluginRegistrant.java` 同步重生成（22:44:51）。**边界**：请仍以本组 22 项为准，不再引用未落地的转达值 |
| 插件文件计数口径 | 交付树 `plugin/flutter_design_windows/**` 实测 14 个文件 = 随包/模板发布的 13 条（`standard_template_manifest.json` 里 13 条 plugin 条目；模板目录与 canonical ZIP 各 13 条） + 本地 `pubspec.lock`；此前"14 个文件"即按 13 + lock 读 |

**边界**：插件契约组已在交付树内留证（22 passed / exit 0，`plugin-contract-group.log` 22:50:59），"日志待从 native worker 取回"的限制解除；但 consumer / package / template 门（`windowsReleaseLaunch`、`windowsOptical`、`openWithNative`、`packageAssetParity`、`packageTests`、`packageGate`、`kotlinCompile`、`templateSync`）仍必须在新源码上重跑；22:45 的 `windowsReleaseBuild` 只证明该刻源码可构建（树内 exe/dll/obj 已落盘），不得替代后续门。Windows 大构建排在 AndroidReady 之前由 root 的独占窗口安排。

### E4 command 差异（工作树相对主树）

| 项 | 变化 | 判断 |
|---|---|---|
| `FlutterDesign.Automation.psm1` | 曾移除 `Components` action 与 `Get-FlutterDesignComponents` | **已恢复**（E5）：从 `component_index.json` 投影，不新增第二份元数据 |
| `flutter-design-contract.json` | 曾去掉 `Components` 枚举与 `componentsData` schema | **已恢复**：action 12 项、`componentsData` 回归 |
| `Test-FlutterDesignAutomation.ps1` | 曾去掉 Components 断言 | **已恢复并前向对齐**：断言按工作树 `component_index.json` 取值（`AlertDialog`），不硬编码已消失的 SnackBar |
| `Test-FlutterPackage.ps1` | 曾不再复制 plugin/updater 进 package archive，删除 `Assert-PackageArchive` | **已按新范围恢复**（E5）：只打包 updater 两件 + ActiveSource helper，模板目录改从 canonical ZIP 提取 |
| Build/Run 描述去掉 Web showcase 构建步骤 | 与 Web 展示改由应用内 loopback 服务承担一致 | 保留，无需恢复 |
| `flutter-design-active-source.json` | 工作树没有（属主树 dispatcher） | 正常 |
| 5 个 2 行差异（`Invoke-FlutterDesignMcp.ps1` 等） | 仅缺文件末尾换行 | 无功能影响 |

### E5 Components action、包内 updater 与模板 staging（按 root 裁定恢复）

| 位置 | 变更 | 证据 |
|---|---|---|
| `command/FlutterDesign.Automation.psm1` | 恢复 `Components` action（12 项）与 `Get-FlutterDesignComponents`：读 `component_index.json` 的 `version` / `selection_policy` / 每个组件的 `replaces`，不新增 schema 或 legacy alias | `Invoke-FlutterDesignAction -Action Components` → `ok=True version=1.4.1+43 components=49 replaced=5`；CLI JSON 同值 |
| `command/flutter-design-contract.json` | 恢复 `Components` 枚举与 `componentsData` | 与主树逐字节一致 |
| `command/Test-FlutterDesignAutomation.ps1` | 12 actions + `componentsData` + Components 的 CLI/MCP 断言 | PowerShell AST `PARSE_OK` |
| `command/FlutterDesign.Automation.psm1` / `Update-FlutterDesign.ps1` | `Get-AutomationContext` 与 updater 都改调共享 `command/FlutterDesign.ActiveSource.ps1`（updater 自建 resolver 已删除）；只重定向已注册 source root | 已注册根 → delivery 根；显式 consumer 根（`tool/package_consumer_smoke`）保持不变 |
| `command/Test-FlutterPackage.ps1` | 只把 `Update-FlutterDesign.ps1`、`.cmd`、`FlutterDesign.ActiveSource.ps1` 打进 archive；模板目录改从 canonical `initialized_blank_flutter.zip` 提取，并保留该 ZIP | canonical ZIP 已由 D 的 FinalSync 修好：126 entries / zip_excluded=161 / zip_drift=0 / zip_forbidden=0，`.tmp/zip-contract-check.dart` → `ZIP_CONTRACT_CHECK_PASS`（126 / 0 generated / 集合相等）。历史归因：本格原先记的是修复前状态——295 条里 169 条是 `windows/flutter/ephemeral/.plugin_symlinks/**` SDK 缓存泄漏，已由 canonical Sync 过滤；staging 仍跳过并断言这些生成路径，打包后再断言 archive 内无生成路径 |

## 风险

1. **消费者 rootpath 默认工程的前向同步**：主树仍是默认工程的发布源。E3 裁定变更后，交付树的原生能力归 `plugin/flutter_design_windows/**`、`windows/runner/**` 回到 stock runner，因此既不能把主树、也不能把旧交付树的 runner 整目录覆盖回来；原生桥/子类化宿主只从 plugin 走。
2. **模板一致性测试**：模板恢复闭环 pass 已完成（manifest 81 / template 24 / runner 5 / plugin 14 / ZIP 134 entries）；旧 73/73（ZIP 126）与未删 5 个 runner 桥文件的 81/139 均已成为历史过渡态。`Sync-StandardTemplate.ps1` 输出 `STANDARD_TEMPLATE_SYNC_PASS=version24; files=81; ownership=content-baseline; zip_entries=134; zip_excluded=161; zip_drift=0; zip_forbidden=0`；`Test-StandardTemplateOwnership.ps1` 39 项断言全部 PASS；`test/package_asset_parity_test.dart` 强 stock5 与插件契约断言两项全部通过。此项模板门已闭环，不再留为 pending。
3. **原生 harness 的证明边界**：`command/Test-OpenWithNative.ps1` 与 Android release probe 都只证明图标查询与解码链路（handler 枚举、RGBA 解码、alpha 可见），不启动任何候选应用，也不覆盖 handler 启动路径，更不覆盖图标栅格/文件头布局；Android probe 只在本机 MuMu 0 上枚举到 1 个图片 handler，样本数受该模拟器限制，且 probe 不是最终交付 APK。已有的 Windows harness 结果（handlers=7 / decodedIcons=5）产自 runner 内联桥时期，E3 把原生换到 plugin 宿主后必须重跑，旧值不作为门证据。
4. **光学与启动仍未验收**：Windows 只有修复前的构建 PASS，exe 启动、Web smoke、无遮挡桌面 Acrylic 光学复查与 Android 运行复查都没有当前证据，不得写成通过。
5. **产物新鲜度（A5 栅格/文件头 + E3 插件化）**：A5 改动 `app_open_with.dart` 及技能/模板镜像，E3 又把原生迁到 plugin 并动了 `pubspec.yaml`、`.pubignore`、Windows 相关测试。两者落地前取得的定向 `flutter analyze`、307 项测试、Windows exe、模板 FinalSync、Windows 原生 harness 与 Android/Web 产物都只代表旧源码。`rootAnalyze`、`rootTestSuite`、`templateSync`、`windowsReleaseBuild`、`openWithNative` 已回退为 pending（旧值保留在 `.tmp/gate-evidence-v1.4.1.json` 的 `priorRecoveryPasses`），其中 `templateSync` 需等 D 重新 Sync 镜像，任何门都不得用旧构建替代。
6. **版本码语义（split-per-abi）**：官方 `FlutterPlugin.kt:673` 把 split 产物的版本码改写为 `abiVersionCode * 1000 + base`，所以 base 43 的 x86_64 split 在 aapt 里就是 4043。最终 split 构建保持 base 43，不额外加 build-number 4043；普通 MuMu 装 x86_64 split 即 4043，可直接覆盖版本码 43 的 probe 安装。
7. **插件化后的接入与打包面（文档已前向更新，剩验证项）**：`docs/component-package.md` 与 `docs/material-surface-contract.md` 已按新裁定改写为"UI package 依赖自有 Windows plugin"（`path: plugin/flutter_design_windows`、经 Flutter 插件图自动注册、标准模板内置同一插件与相对 path 依赖），旧的"不是 Windows plugin / 未来需 pub add"措辞已删除；`docs/handover-windows-caption-and-package-parity.md` 加了带日期的前向更新指针，其余保留为该日审计记录。`.pubignore` 的 `/windows/` 与 `.gitignore` 的对应规则**必须保留**：它们只排除仓库根的 stock host，避免把 `windows/flutter/ephemeral/**` 这类 SDK 缓存带进发布；嵌套 `plugin/flutter_design_windows/windows/**` 不受影响，已由 `build/package/flutter_design-1.4.1+43.zip`（331 entries、plugin 14 条、根 `windows/` 0 条）实物证实。仍需验证：新 archive 的 package gate，以及标准模板是否已内置 `plugin/**`（交付模板当前还没有，等 native/template freeze）。root 转达的 B 结果（Automation PASS 50 项 + strict UTF-8、plugin staging 14 / 缓存 0、upload 去掉独立 tag）在原生 worker 日志到达前只作记录，不作门证据。


## E5. 2026-10-16 补正：Web 缩放差异是有效遗漏

上表把 `web_faststart_template.dart` 的 viewport / touch-action 删除归为模板冲突，这一判断已被真实浏览器验证纠正：发布页原生双指保持 1.0×；恢复宿主覆盖后达到约 3.34×。启用语义后，Flutter 的可滚动 `flt-semantics` 又会设置 none，已一并通过公共生成器修复。viewport 继续由 Flutter 引擎提供。

本次 7 处 Dart 差异中，其余是应保留的新版接线；主从、导航、Toast、桌面弹出与混合卡片等既有恢复记录继续适用，未知“内容条”原名仍不作推断。模板 29 补入两个受管 Web 引导文件；真实解压模板 Wasm 构建、首帧与原生双指缩放已验证。最终证据见 `.tmp/web-zoom-20261016/verification.json` 和最新转交文档。

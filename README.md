这里面的文本禁止更改
flutterdesign是一个组件库，本地其他项目可直接调用这里的插件 方法 技能 来做项目
如果不能做成package的能力，做成插件或cli，mcp可一键生成的标准页面等等，插件必须是一键安装，不得是云端的，必须本地
注意，展示应用必须是flutter壳+我们的各种组件+官方组件和插件 模版  插件实现的应用，里面的各种逻辑必须能够直接在本地其他flutter工程直接引用package或plugin然后可以随上游自动更新，如果你改代码时发现一些东西不符这个要求，顺手做了
展示应用只是展示我们的组件，他的各种实现必须一键打包其他项目可直接简单使用
该项目通过mcp，cli能力提供material组件支持，尤其自有组件package，实现更好的material效果，通过官方能力支持文档和开源的方案以及flutter插件，快速解决 亚克力材质 多窗口方案 Windows下字体渲染大小不一问题 flutter自带的material层级色不好 桌面端顶栏自绘处理 移动端性能低下 桌面端dpi与内容缩放处理防止太像移动端应用 等等，并提供一个我们自行制作的flutter工程空白模板（已经对所有问题进行了处理）来实现更好地创建优秀flutter应用以及优秀material3ui设计，并提供一键创建自有标准页面来实现页面统一


## 开源参考与许可

- [Flutter Web engine — font collection](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/web_ui/lib/src/engine/skwasm/skwasm_impl/font_collection.dart)：字体通过 AssetManager 的 Fetch 响应读取字节，FastStart 对字体使用 `as="fetch"` 预加载，与引擎请求类型对齐。启动器观察预加载的完成事件或已完成的 Resource Timing，保留响应供引擎消费，不再主动重复 fetch；`runApp()` 与资源加载并行。
- [Flutter shared_preferences — InMemorySharedPreferencesAsync](https://github.com/flutter/packages/blob/main/packages/shared_preferences/shared_preferences_platform_interface/lib/in_memory_shared_preferences_async.dart)：公共展示应用的消费测试复用官方异步内存存储后端，读取 package 的真实规则资产并验证可编辑界面；原生存储插件由实际应用宿主注册。
- [pichillilorenzo/flutter_inappwebview](https://github.com/pichillilorenzo/flutter_inappwebview)（Apache-2.0）：标准内置 Web 页面直接使用稳定版 `6.1.5`，Windows 由 WebView2、Android 由系统 WebView 承载。标签身份、增关与重排复用本项目已有 `AppTabbedWorkspaceController`；历史 `FdDraggableTabStrip` 的拖拽标签交互由公共标签栏承接。正式 package ZIP 按模板清单携带两个本地 WebView 依赖的运行时源码与许可文件，解压后可直接解析依赖。
- [flutter/packages — flutter_svg](https://github.com/flutter/packages/tree/main/third_party/packages/flutter_svg)（MIT）：直接绘制网站提供的 SVG favicon，和 Flutter 的位图解码共同覆盖网站图标。
- [letsar/flutter_slidable](https://github.com/letsar/flutter_slidable)（MIT）：会话行直接复用 `Slidable` / `ActionPane` 展开移动端动作；同一组受控动作也由公共自适应菜单供桌面和键盘操作。头像、尾部状态和回调由业务提供，桌面密度与无障碍行为由公共侧栏维护。
- [incrediblezayed/file_saver](https://github.com/incrediblezayed/file_saver)（BSD-3-Clause）：规则包导出复用 `0.7.0` 的平台保存能力，Android 通过文档保存流程处理 scoped storage，桌面选择保存位置，Web 使用浏览器下载。
- [bdlukaa/fluent_ui](https://github.com/bdlukaa/fluent_ui)（BSD-3-Clause）：参考其 `Typography` 的字体角色与辅助文字 12/16。[microsoft/vscode](https://github.com/microsoft/vscode/blob/main/src/vs/workbench/browser/media/part.css)（MIT）的工作区内容与标签使用 13px；FlutterDesign 借鉴其紧凑工作区排版，在公共桌面策略中统一字号、行高与行密度，系统 DPI 和文字缩放各自生效。

液态玻璃导航参考 Han1mePlus 的集成路线，实际复用独立依赖。

- [1wc10086/Han1mePlus](https://github.com/1wc10086/Han1mePlus)（AGPL-3.0）：参考其玻璃底栏集成路线；本项目只借助同一独立玻璃库。
- [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)（MIT）：本工程 pubspec 固定 `liquid_glass_widgets: 1.11.0`，适配层委托上游 `GlassPage` / `GlassTabBar.bottom`；Han1mePlus 声明的对应版本为 `^0.27.0`。
- [flutter/flutter](https://github.com/flutter/flutter)（BSD-3-Clause）：参考 [#156464](https://github.com/flutter/flutter/issues/156464) 的输入宿主限制及官方 [Web 嵌入文档](https://github.com/flutter/website/blob/main/sites/docs/src/content/platform-integration/web/embedding-flutter-web.md)，FastStart 复用 `initializeEngine({hostElement})`，以布局视口容器承载画布，并通过标准 CSS `touch-action: pinch-zoom` 保留浏览器双指缩放。单指手势仍交给 Flutter；共享壳补齐嵌入模式缺少的键盘避让。
- 独立 Kotlin Design 工程：`D:/vibecoding/project/kotlin-design-template/skill-package/kotlin-app-design`

详细说明见 [docs/liquid-glass-upstream.md](docs/liquid-glass-upstream.md)。

## 桌面内容密度

亚克力只用于窗口根背景、标题栏和导航表面。侧栏主从与聊天/工程的详情内容默认使用不透明 `ColorScheme.surface`，紧凑模式推入的详情页遵循同一规则。此边界由公共组件维护；显式传入的颜色继续由调用方控制。实现复用 [Flutter Material](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/material.dart) 的主题 surface 绘制，模板 33 同步这一默认行为。

FlutterDesign 根据原生平台或 Web User-Agent 自动选择桌面主题和组件布局。`AppTheme.create` 通过公共 `AppDesktopDensity` 应用紧凑工作区字体：普通正文、导航与列表标签 13/18，强调正文 14/20，辅助文字 12/16，pane 标题 18/24。`AppAdaptiveNavigationBar` 与工程/聊天列表共同消费该策略；普通单行桌面条目最小 28dp，系统文字放大时按实际排版扩高。DPI 由 Flutter 引擎处理，系统文字缩放和应用文字偏好独立保留，移动端继续使用 Material 触控排版。

字号角色参考 [Microsoft Windows Typography](https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/typography)，紧凑工作区采用上述 VS Code 排版尺度；常规字重 400、强调字重 600。Windows 原生端自动选择 Segoe UI，并以 Microsoft YaHei UI 回退中文；Web 保留渲染引擎的字体加载与回退路径，保留 Material 组件和色彩体系。字号单位为逻辑像素，125% DPI 由引擎换算为物理像素，应用不再次乘 DPI。

目录网格通过公共 `AppResponsiveGridDensity.of(context)` 自动获得桌面或移动密度；桌面默认卡片高度 128dp、间距 12dp，业务显式指定的尺寸优先。展示应用只将公共密度结果交给 `AppResponsiveGrid`，不再维护私有桌面卡片规则。调用方使用 `AppTheme.create` 与标准组件即可获得对应排版，应用文字偏好在根部接入一次 `AppTextScale`。批量查询 `AppTheme`、`AppDesktopDensity`、`AppTextScale`、`AppResponsiveGridDensity` 可获取公共导入和使用要求。

## 下游更新

直接引用 `flutter_design` 的本地 path 依赖时，组件源码由 Pub 指向同一个上游目录；上游修改在下游下一次构建或重新加载时生效，无需复制组件。使用标准模板生成、持有 ownership 基线的工程，通过同一个更新入口同步受管文件：

```powershell
pwsh -File D:/vibecoding/project/flutter-design/command/Update-FlutterDesign.ps1 -ProjectRoot D:/vibecoding/project/my-app
```

也可执行 `dart run flutter_design:flutter_design_update --project-root .`。入口复用官方 Pub 的依赖解析和现有 `update_standard_template.ps1` 的 ownership/fork 逻辑；业务修改过的受管文件保留为 fork，不会被上游覆盖。`-DryRun` / `--dry-run` 只报告计划，Windows 原生插件变化仍需完整重建下游。已发布的应用二进制需要重新构建和发布才能带入新组件。

旧入口只刷新 package 依赖，受管模板需要另行更新；本次将模板传播接入同一个入口。验收脚本 `command/Test-UpdatePropagation.ps1` 覆盖真实 package 消费、上游 v1→v2 无需再次 pub get 的传播、模板旧版本更新及业务 fork 保留。依赖解析复用 [dart-lang/pub](https://github.com/dart-lang/pub)（BSD-3-Clause）的官方 `pub add` 和 `package_config.json`；未维护另一套 YAML 解析器。

需要持续继承组件修复的本地工程应直接依赖同一份 `flutter_design` package，并使用 `package:flutter_design/flutter_design.dart` 的公共 API。模板中的源码副本只在运行更新命令时同步，不会随 `flutter build` 自动复制。已有依赖若解析到另一份 checkout，更新入口会报告 `dependencyState: fork` 并保留原指向；需要由工程明确选择跟踪的上游。旧模板缺少 ownership 基线时，统一入口会报错，补齐基线后才能更新，不能将零文件更新视为成功。

## 纯标题工程与聊天侧栏

`AppAdaptiveConversationSidebar.chat` / `.project` 支持 `titleOnly: true`：主栏隐藏简介与装饰图标，单个工程直接显示条目并以项目名作为页头。默认模式仍保留原有工程分组展开。桌面采用公共紧凑排版，系统文字放大时行高跟随扩展，手机保留触控行高；DPI 继续由 Flutter 引擎处理。展示应用已开启此模式，组件主栏页头也统一使用自动返回。

实现参考官方 [Flutter ListTile](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/material/list_tile.dart) 按文本与最小行高布局的逻辑，以及 [fluent_ui tree_view](https://github.com/bdlukaa/fluent_ui/blob/master/lib/src/controls/navigation/tree_view.dart) 的受控选择与展开节点语义；使用本工程公共组件承载布局，业务只提供数据和回调。

## 自动返回语义

非主页面的独立路由默认获得返回入口：`AppPageHeader` 与显式 opt-in 的 `AppMasterDetailPaneHeader` 通过公共 `AppAutoPageBackButton` 判断当前 route 的 `ModalRoute.impliesAppBarDismissal`，主页面与首路由不显示返回，点击统一走 `Navigator.maybePop`。业务显式传入的 `leading` 始终优先；同一路由内的 detail pane 不因整页可退出而各自显示返回。实现参照 [flutter/flutter](https://github.com/flutter/flutter)（BSD-3-Clause）的 [AppBar](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/app_bar.dart) 自动 leading 与 [BackButton](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/action_buttons.dart) 的弹栈行为。

## 标准内置 Web 页面

`AppWebPage`、`AppWebPageController` 和 `AppWorkspaceTabBar` 通过公共 package 导出。网页内核复用 [pichillilorenzo/flutter_inappwebview](https://github.com/pichillilorenzo/flutter_inappwebview) 6.1.5（Apache-2.0），SVG 网站图标使用 [flutter/packages](https://github.com/flutter/packages/tree/main/third_party/packages/flutter_svg) 的 `flutter_svg`。移动端为顶部功能栏和底部地址栏；桌面为可新增、关闭、拖拽重排的标签栏和顶部地址栏，标签切换保留原网页实例。Windows 依赖 WebView2 Runtime；Web iframe 受目标网站嵌入政策限制。

导航未设置拦截回调时，使用内核默认导航；Windows 插件会将已启用拦截后的空回调结果解释为取消，不能无回调开启 `useShouldOverrideUrlLoading`。

## Windows 独立发布包

`upload.cmd` 构建 Windows 与 Web，再由 `tools/New-WindowsReleaseArchive.ps1` 每次重新生成归档。ZIP 根目录保留 EXE、DLL 和 `data/`，同级 `web/` 包含完整 Web 构建；`AppWebShowcaseServer` 优先读取此目录。验收须解压运行，核对本地展示服务能返回首页、bootstrap 和实际 JS/Wasm 资源。

已有稳定构建可直接打包：`pwsh -File tools/New-WindowsReleaseArchive.ps1 -DestinationPath build/package/flutter-design-windows.zip`。归档使用 [dotnet/runtime](https://github.com/dotnet/runtime)（MIT）的 `System.IO.Compression.ZipArchive` / `ZipFileExtensions`；夹具检查运行 `pwsh -File tools/Test-WindowsReleaseArchive.ps1`。

## Web 浏览器缩放

新建工程使用标准模板的 `web/index.html` 和 `AppWindowsShell`。现有工程执行 `dart run flutter_design:flutter_design_web_faststart --project-root .`，由公共 FastStart 工具统一更新启动页；应用根 builder 接入公共 `AppWindowsShell`。

启动器通过官方 `hostElement` API 把 Flutter 放入 `100vw × 100dvh` 布局容器。浏览器双指放大时，画布保持布局尺寸，避免按缩小后的可见视口再次缩小而出现留白。共享壳观察 `visualViewport`，将键盘遮挡距离与引擎已有 `viewInsets.bottom` 取较大值，保留编辑状态。此适配只在 Web 生效。更新后重新构建 Web，并把完整产物放入 Windows 发布包的 `web/`。

## 组件与模板验证

组件布局、状态和交互执行 `flutter test`。纯文件资产与归档校验使用 Dart 官方 [dart-lang/test](https://github.com/dart-lang/test)（BSD-3-Clause）：`dart test test/package_asset_parity_test.dart`，检查源文件字节、受管文件 ownership、原生插件镜像及模板 ZIP 条目。此用例使用 Dart VM 执行；断言与 Flutter 测试中的原校验相同。

受管源码、模板目录与 ZIP 保持同一份原始字节；根 `.gitattributes` 对这些目录关闭 Git EOL 转换，源归档和新 clone 直接复用这些字节，`package_asset_parity_test.dart` 继续按字节比较。

## 导航、亚克力与玻璃导航预热（2026-10-17）

桌面主导航复用公共 `AppVerticalSplitRatioHandle` 的 `navigation` 握纹样式，命中区 32dp，可调宽度为 160–480dp，并为正文保留最小宽度；标准主从比例仍支持 1:6～6:1。两种样式共用松手、返回页面和键盘状态处理。比例计算参考 [toshiaki-h/split_view](https://github.com/toshiaki-h/split_view) 的 pane weight 与分割区域处理。

标题、设置页二分类栏和主工作区通过公共 `AppAcrylicMaterial` 读取同一窗口材质进度；聊天导航读取 `AppSurfaceHierarchy.navigationSurface`。弹窗、按钮、上下文侧栏及显式背景覆盖仍使用独立不透明表面。新建工程通过标准模板及 manifest 受管更新获得公共组件；普通 `flutter create` 不会自动获得这些能力。

展示应用在首帧后调用 `AppLiquidGlassPage.prewarm()`，直接复用 [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets) 1.11.0 的 `LiquidGlassWidgets.initialize()`；导航继续使用上游真实背景采样与原有质量。组件用法和要求可用 MCP/CLI 批量查询，Skill 主文本仅负责入口与基本规则。

### 波浪容量与动画复用

`AppCircularCapacityIndicator` 直接消费 `AppWavyProgressIndicator.circular`，共用波浪形状与相位动画；使用量仍由受控进度决定，底轨透明，系统要求减少动画时停止运动。容量组件不再维护第二套圆弧 painter。开源核查依据为 Flutter 的 [Material 3 Expressive 跟踪](https://github.com/flutter/flutter/issues/168813) 与工程已有公共波浪实现；本次复用本项目组件，未引入另一套绘制库。

### Android stable WebView compatibility

The Android host and initialized template use AGP 8.13.2 with the stable `flutter_inappwebview` 6.1.5 package. Its Android 1.1.3 implementation still requests `proguard-android.txt`, removed by AGP 9. The [upstream build](https://github.com/pichillilorenzo/flutter_inappwebview/blob/master/flutter_inappwebview_android/android/build.gradle) has moved to the optimized ProGuard default; this release retains the stable package and its supported build baseline. R8 shrinking and the project Release certificate remain enabled. Gradle defaults use one worker and a 2 GiB heap.

## 胶囊数值滑块与移动横屏导航

业务使用公共 `AppSlider`：长胶囊轨道内的小圆直接显示当前值，离散范围保留节点。组件内部复用 [Flutter Slider](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/slider.dart) 的拖动、键盘、RTL 与可调节语义；局部 Overlay 沿用 [Flutter #190357](https://github.com/flutter/flutter/issues/190357) 的隔离方式。原 Material `Slider` 在展示目录和查询策略中禁用，并明确推荐 `AppSlider`；媒体、图片编辑和文字偏好消费同一公共控件。

移动竖屏保持 `NavigationBar`，移动横屏将同组目的地改为图标与文字纵向排列、垂直居中的 `NavigationRail`；桌面侧栏继续使用自己的密度、宽度与拖动交互。导航逻辑复用 [Flutter NavigationRail](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/navigation_rail.dart)，选中项与页面状态由同一模型持有。并列主从详情层的左上、左下圆角由公共布局维护，桌面保持 10dp、移动保持 24dp，紧凑独立页面保留自身形态。

## 组件与插件使用规则

规则页直接嵌入公共 `AppRulesEditor`，由 `AppRulesController` 和 `AppRulesCatalog` 读取组件查询元数据、共享规则块与公共插件目录。规则按唯一 ID 编辑，同一条共享规则在所有适用组件中同步显示；本机覆盖独立持久化，默认源码保持只读。界面可搜索中英文组件或插件、编辑保存，并通过“导出全部”生成含版本、身份、来源、原文、修改和适用对象的 UTF-8 JSON 规则包。将该文件交给代理后，可按来源与规则 ID 审查并更新上游默认规则。

## Windows WebView 正常关闭

标准 Web 页面保持稳定 `flutter_inappwebview 6.1.5`，随包保留 umbrella 与 Windows `0.6.0` 源码及 LICENSE。公共依赖链从 `plugin/vendor/flutter_inappwebview` 指向相邻 Windows 包，下游直接引用 FlutterDesign 即可继承修复，不依赖应用级 `dependency_overrides`。

真实转储确认旧实现于 DLL detach 阶段释放静态 compositor，触发 `dcomp` / `coremessaging.dll` 访问冲突。本地补丁把共享资源释放移到最后一个 manager 卸载时，并按视图、composition、environment 的依赖顺序清理；runner 在窗口析构后才反初始化 COM。修改集中在 [上游 Windows manager](https://github.com/pichillilorenzo/flutter_inappwebview/blob/master/flutter_inappwebview_windows/windows/in_app_webview/in_app_webview_manager.cpp) 对应的本地源码。当前修复的 Debug 已完成两次正常关闭，退出码均为 0，对应 PID 无新增 Application 1000；最终发布版仍需按交付门禁验收。

公共 `plugin/window_chrome_host.cpp` 的 Windows 标题栏自绘 `WM_NCACTIVATE` 分支曾返回 0，否决 owner 窗口失活，导致 Save As 对话框无法取得激活；现在只在该自绘分支返回 TRUE，最小化仍交给默认处理。依据 [Microsoft WM_NCACTIVATE](https://learn.microsoft.com/en-us/windows/win32/winmsg/wm-ncactivate) 与 [Chromium HWNDMessageHandler::OnNCActivate](https://github.com/chromium/chromium/blob/main/ui/views/win/hwnd_message_handler.cc) 的自绘分支。

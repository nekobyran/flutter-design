这里面的文本禁止更改
flutterdesign是一个组件库，本地其他项目可直接调用这里的插件 方法 技能 来做项目
如果不能做成package的能力，做成插件或cli，mcp可一键生成的标准页面等等，插件必须是一键安装，不得是云端的，必须本地
注意，展示应用必须是flutter壳+我们的各种组件+官方组件和插件 模版  插件实现的应用，里面的各种逻辑必须能够直接在本地其他flutter工程直接引用package或plugin然后可以随上游自动更新，如果你改代码时发现一些东西不符这个要求，顺手做了
展示应用只是展示我们的组件，他的各种实现必须一键打包其他项目可直接简单使用
该项目通过mcp，cli能力提供material组件支持，尤其自有组件package，实现更好的material效果，通过官方能力支持文档和开源的方案以及flutter插件，快速解决 亚克力材质 多窗口方案 Windows下字体渲染大小不一问题 flutter自带的material层级色不好 桌面端顶栏自绘处理 移动端性能低下 桌面端dpi与内容缩放处理防止太像移动端应用 等等，并提供一个我们自行制作的flutter工程空白模板（已经对所有问题进行了处理）来实现更好地创建优秀flutter应用以及优秀material3ui设计，并提供一键创建自有标准页面来实现页面统一


## 开源参考与许可

- [pichillilorenzo/flutter_inappwebview](https://github.com/pichillilorenzo/flutter_inappwebview)（Apache-2.0）：标准内置 Web 页面直接使用稳定版 `6.1.5`，Windows 由 WebView2、Android 由系统 WebView 承载。标签身份、增关与重排复用本项目已有 `AppTabbedWorkspaceController`；历史 `FdDraggableTabStrip` 的拖拽标签交互由公共标签栏承接。
- [flutter/packages — flutter_svg](https://github.com/flutter/packages/tree/main/third_party/packages/flutter_svg)（MIT）：直接绘制网站提供的 SVG favicon，和 Flutter 的位图解码共同覆盖网站图标。
- [bdlukaa/fluent_ui](https://github.com/bdlukaa/fluent_ui)（BSD-3-Clause）：桌面文字节奏参考其 `Typography` 的正文 14/20、辅助文字 12/16；FlutterDesign 保留 Material 角色，通过桌面主题统一处理控件密度、行高与留白，系统 DPI 和文字缩放各自生效。

液态玻璃导航参考 Han1mePlus 的集成路线，实际复用独立依赖。

- [1wc10086/Han1mePlus](https://github.com/1wc10086/Han1mePlus)（AGPL-3.0）：参考其玻璃底栏集成路线；本项目只借助同一独立玻璃库。
- [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)（MIT）：本工程 pubspec 固定 `liquid_glass_widgets: 1.11.0`，适配层委托上游 `GlassPage` / `GlassTabBar.bottom`；Han1mePlus 声明的对应版本为 `^0.27.0`。
- [flutter/flutter](https://github.com/flutter/flutter)（BSD-3-Clause）：参考 [#156464](https://github.com/flutter/flutter/issues/156464) 的输入宿主限制及官方 [Web 嵌入文档](https://github.com/flutter/website/blob/main/sites/docs/src/content/platform-integration/web/embedding-flutter-web.md)，FastStart 复用 `initializeEngine({hostElement})`，以布局视口容器承载画布，并通过标准 CSS `touch-action: pinch-zoom` 保留浏览器双指缩放。单指手势仍交给 Flutter；共享壳补齐嵌入模式缺少的键盘避让。
- 独立 Kotlin Design 工程：`D:/vibecoding/project/kotlin-design-template/skill-package/kotlin-app-design`

详细说明见 [docs/liquid-glass-upstream.md](docs/liquid-glass-upstream.md)。

## 桌面内容密度

亚克力只用于窗口根背景、标题栏和导航表面。侧栏主从与聊天/工程的详情内容默认使用不透明 `ColorScheme.surface`，紧凑模式推入的详情页遵循同一规则。此边界由公共组件维护；显式传入的颜色继续由调用方控制。实现复用 [Flutter Material](https://github.com/flutter/flutter/blob/stable/packages/flutter/lib/src/material/material.dart) 的主题 surface 绘制，模板 33 同步这一默认行为。

FlutterDesign 根据原生平台或 Web User-Agent 自动选择桌面主题和组件布局。参考 [bdlukaa/fluent_ui](https://github.com/bdlukaa/fluent_ui)（BSD-3-Clause）的 Windows 字体角色：正文 14/20，辅助文字 12/16；复用 [flutter/flutter](https://github.com/flutter/flutter) 的 `VisualDensity.compact`、控件主题和自适应约束处理几何。DPI 继续由 Flutter 引擎处理，系统文字缩放和应用文字偏好独立保留。

桌面文字和留白分别遵循 [Microsoft Windows Typography](https://learn.microsoft.com/en-us/windows/apps/design/signature-experiences/typography) 与 [Content layout and spacing](https://learn.microsoft.com/en-us/windows/apps/design/basics/content-basics)：正文 14/20、辅助文字 12/16，紧凑 pane 标题使用 18/24 的 Body Large Strong；常规字重 400、强调字重 600。Windows 原生端自动选择 Segoe UI，并以 Microsoft YaHei UI 回退中文；Web 保留渲染引擎的字体加载与回退路径，保留 Material 组件和色彩体系。字号单位为逻辑像素，125% DPI 由引擎换算为物理像素，应用不再次乘 DPI。

桌面目录卡片保留 16dp 内容内边距与卡片间距，标准导航、设置页和菜单复用公共桌面尺寸；文字缩放仍按实际排版扩高。调用方使用 `AppTheme.create` 与标准组件即可获得对应布局，应用文字偏好在根部接入一次 `AppTextScale`。批量查询 `AppTheme`、`AppTextScale`、`AppResponsiveGrid` 可获取公共导入和使用要求。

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

## 导航、亚克力与玻璃导航预热（2026-10-17）

桌面主导航复用公共 `AppVerticalSplitRatioHandle` 的 `navigation` 握纹样式，命中区 32dp，可调宽度为 160–480dp，并为正文保留最小宽度；标准主从比例仍支持 1:6～6:1。两种样式共用松手、返回页面和键盘状态处理。比例计算参考 [toshiaki-h/split_view](https://github.com/toshiaki-h/split_view) 的 pane weight 与分割区域处理。

标题、设置页二分类栏和主工作区通过公共 `AppAcrylicMaterial` 读取同一窗口材质进度；聊天导航读取 `AppSurfaceHierarchy.navigationSurface`。弹窗、按钮、上下文侧栏及显式背景覆盖仍使用独立不透明表面。新建工程通过标准模板及 manifest 受管更新获得公共组件；普通 `flutter create` 不会自动获得这些能力。

展示应用在首帧后调用 `AppLiquidGlassPage.prewarm()`，直接复用 [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets) 1.11.0 的 `LiquidGlassWidgets.initialize()`；导航继续使用上游真实背景采样与原有质量。组件用法和要求可用 MCP/CLI 批量查询，Skill 主文本仅负责入口与基本规则。

### Android stable WebView build

The Android host and initialized template use AGP 8.13.2 with the stable `flutter_inappwebview` 6.1.5 package. Its Android 1.1.3 implementation still requests `proguard-android.txt`, removed by AGP 9. The [upstream build](https://github.com/pichillilorenzo/flutter_inappwebview/blob/master/flutter_inappwebview_android/android/build.gradle) has moved to the optimized ProGuard default; this release retains the stable package and its supported build baseline. R8 shrinking and the project Release certificate remain enabled. Gradle defaults use one worker and a 2 GiB heap.

# Luma UI Lab

面向 Windows 与 Android 的 Flutter Material 3 UI 展示模板。项目使用同一套页面、状态和回调，并通过 package 级 `AppAdaptiveNavigationBar` 实现移动端竖屏底栏、移动端横屏旧式侧栏、桌面端常驻侧栏。桌面竖屏或宽度不足 1200dp 时侧栏收缩为 72dp 图标态；桌面宽屏横屏恢复完整侧栏。选中状态、语义、曲线高亮、页面状态与路由保持一致。标准主从与侧边栏主从同样复用一份状态与详情模型。

## 顶层页面

- **控件**：应用自有控件目录与可交互测试页，包含动作菜单、文件选择、“更多方式打开”、标准/侧边栏主从、无缝卡片、灵动岛消息、Toast，以及视频、图片、文本和音乐控件。

- **页面**：标准页面模板集合，包含设置页、列表页与详情页。标准设置页在宽屏使用贴边双 pane 主从布局，在紧凑屏使用真实独立详情路由。
- **动画**：集中展示独立页面转场、同路由内容切换、自有 Material 弹窗、侧边栏展开/收起、无缝容器变换、灵动岛窗口变形，以及底部、右上和顶部三类 Toast 动画。

- **规则**：直接展示当前 Flutter Design 规范 Markdown，便于对照控件、页面、动效与平台规则。

## 设计特性

- Material 3 与语义化 `ColorScheme`，支持亮色、暗色与跟随系统主题。
- Material 层级色与 Android/Kotlin M3 对齐：`DynamicColorBuilder` 提供的系统动态调色板由 `AppTheme.create` 原样采用，不重新派生 seed、不二次施加 alpha，因此 `surface` 及其 container 层级与系统主题一致，主题色只出现在选中、按钮与强调语义上。
- 桌面材质（Mica/Acrylic 观感）只落在主底层背景、各导航栏与 32dp 标题栏：原生侧按 `accent 清除 → frame 全窗口延伸 → 抑制 caption 颜色 → DWMWA_SYSTEMBACKDROP_TYPE` 顺序请求，Flutter 侧在 Widget 树根部铺一层由桌面壁纸解码并模糊得到的材质层，配合 `micaSurface .42` / `acrylicOverlay .58` / `navigationSurface .72`；弹窗、菜单、卡片、按钮、输入框与推入页面保持不透明 `surface`，标题栏是同层透明覆盖，因此背景连续延伸到顶栏而不是多出一条层级色带。
- 自适应导航只维护一个 package 控件与 `AppAdaptiveNavigationController`：移动端竖屏为底栏，移动端横屏为完整 Material sidebar；Windows/macOS/Linux 始终为侧栏。桌面竖屏或宽度小于 1200dp 时侧栏收缩到 72dp，仅显示应用图标、快捷动作图标和目的地图标；恢复宽横屏后显示应用名、快捷胶囊和目的地标题。280ms emphasized curve 高亮指示器支持反向、reduced-motion 与状态保持。
- 标准主从默认使用贴边双 pane：无额外 gap、无详情圆角、无 `Divider`/`VerticalDivider`，主从标题统一通过共享 pane header 对齐；紧凑屏详情使用真实 `AppIndependentPageRoute`。
- 侧边栏主从保留旧版展开/收起语义：展开约 192ms、收起约 160ms，侧栏移动约 0.5W、内容移动约 1.0W；紧凑屏保持详情为主页面并以应用自有左侧上下文覆盖层提供导航。
- 独立页面转场：进入约 260ms、返回约 300ms；同路由内容切换基线约 220ms，并统一响应系统 `disableAnimations`。
- 无缝容器变换从实际来源几何连续过渡到目标 Material surface，进入约 280ms、返回约 240ms；目标既可为带模糊/遮罩的模态详情，也可为不阻塞页面交互的另一张卡片。来源与目标内容各自保持固定排版尺寸，文字只做平滑渐隐/渐显与轻微位移，不随容器拉伸或反复重排。
- `AppDynamicIslandMessage` 使用 120×27 → 330×82 的灵动岛窗口变形、WinIsland 对齐的宽/高/圆角 spring，以及 220ms 内容进入 / 280ms 内容退出；文字固定按最终消息尺寸排版。Windows 通过 topmost/no-activate layered tool window 显示在其他应用上方，Android 通过用户授权后的 `TYPE_APPLICATION_OVERLAY` 显示应用外消息。
- Toast 支持底部堆叠、右上卡片和顶部展开三种族系；包含进入/退出动画、底部寿命进度、点击展开详情，以及底部 Toast 右滑移除与详情打开期间暂停寿命等交互。

- Windows 32dp 透明自绘顶栏 overlay：窗口样式移除 `WS_CAPTION`，页面/侧栏/主从背景从 y=0 延伸到窗口顶部，同时保留原生缩放、拖动、Snap、系统菜单与标题按钮命中区。
- Android 使用 edge-to-edge 与高刷新率请求逻辑；Release 采用固定项目签名、代码/资源收缩、混淆和按 ABI 拆分构建。
- “更多方式打开”由应用自绘候选列表负责展示；Android 使用显式 Activity 启动并处理 FileProvider/cache 路径，Windows 使用原生 Shell/COM 桥接，不依赖系统 chooser 作为 UI。
- 触控、键鼠、Tooltip、Semantics 与 reduced-motion 基础支持完整保留。

## 运行与验证

```powershell
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Analyze
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Test
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildAllDebug
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildWindowsRelease
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildAndroidReleaseSlim
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action RunWindowsDebug
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action OptimizeWebFastStart -TargetProjectRoot D:\path\to\flutter-app
```

也可以直接使用 `command/flutter-client-*.cmd` 包装脚本。Windows 主机上 Flutter `flutter_tester.exe` 偶尔存在宿主级不稳定，因此项目的 `Test` 动作先运行完整套件，并只在检测到宿主异常时按测试文件隔离回退，避免把引擎进程问题误判为 Dart 测试失败。

## MCP + CLI 自动化契约

CLI 与 MCP 共用 `command/FlutterDesign.Automation.psm1` 中的 action、参数、结果、错误和退出码。公开 JSON Schema 位于 `command/flutter-design-contract.json`，MCP stdio 入口为 `command/flutter-design-mcp.cmd`，契约回归入口为 `command/flutter-design-contract-test.cmd`。完整注册与调用说明见 `docs/automation-contract.md`。

当前发布基线为 **v1.2.3 / 1.2.3+28**；正式 GitHub Release 只从通过最终门禁的同一提交生成。

## 作为组件 package 使用

业务代码只从稳定入口导入，不依赖 `lib/src/`：

```dart
import 'package:flutter_design/flutter_design.dart';
```

公开入口覆盖自有组件、所需平台契约、Material 主题、独立页动画，以及标签页与宿主多窗口共享的 detach/reattach 会话契约。完整映射与生命周期说明见 `docs/component-package.md`；独立 consumer 与 package 校验入口为：

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1
```

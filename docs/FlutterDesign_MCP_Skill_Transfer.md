# FlutterDesign MCP / Skill 强化转交文档

## 项目
本地项目：D:\vibecoding\project\flutter-design

## 本次目标与验收状态（2026-10-13）

- 已完成 MCP 的 Tools、Resources、ResourceTemplates、消费者 Roots 聚合，以及 components / reference_links / doctor 三个直接查询工具。
- 已完成 Skill 选型规则减重，索引现有 50 个组件（新增官方滑块的公共语义宿主）；根文件维持英文、13 个规范分区和 6144 字节上限。
- 已完成官方 Dart 的真实运行时资源验收：实际 Flutter 应用连接 DTD 后，从统一 MCP 列出资源并读回真实内容；协议夹具与真实运行证据分别记录。
- 已完成模板 25 本地交付 ZIP 的独立消费者验证：334 个文件逐字节一致，实际解压后完成依赖解析、分析、插件来源核对与公共组件测试；Windows 原生能力通过传递插件依赖自动注册，消费者无需复制 runner 桥。
- 已将安装中的 Flutter Skill 同步到 50 个组件、模板 25：82 个受管文件零漂移，模板 ZIP 135 项；仅传播已确认的上游改动，旧 runner 桥已迁入插件。
- 本文及交付树中的同名文档保持一致。FlutterDesign v1.4.1 的正式发布仍由最终平台运行、光学和发布门禁决定；本文不代表这些门禁已全部通过。

README.md 与 INSTRUCTION.md 禁止修改。核心约束：
- FlutterDesign 是本地可复用的 package / plugin / CLI / MCP / Skill 集合。
- 展示应用只展示，不承载核心实现。
- 能做 package 的优先 package；否则才用 plugin / CLI / MCP。
- 所有能力必须本地运行，不依赖云端运行时。
- Flutter 与 Kotlin Design 的共享控件规则需要同步。
- 不覆盖其他并发线程修改，只允许 forward edit。

## 当前 FlutterDesign MCP 状态
项目级 MCP：flutterdesign
入口：command\Invoke-FlutterDesignMcp.ps1
服务端：tool\flutter_design_mcp_server.dart
自动化测试：command\Test-FlutterDesignMcp.ps1
版本：FlutterDesign MCP 2.1.0（已实测通过，配置单一来源 command\flutter-design-mcp-upstreams.json 已同步）

已验证核心能力：
- MCP initialize 正常，协商 Tools、Resources（含 ResourceTemplates）与 Roots 能力。
- 本地自有核心工具 8：
  - `flutter_design.execute`：执行自动化契约命令。
  - `flutter_design.capabilities`：查询自动化契约能力集。
  - `flutter_design.upstreams`：展示官方与第三方 MCP 状态、仓库、命令与可用性。
  - `flutter_design.refresh`：平滑重启上游 MCP 并重新发现工具/资源。
  - `flutter_design.sync_upstreams`：从 GitHub 源码构建/更新本地二进制。
  - `flutter_design.components`：低 token 直出 50 个组件元数据与选型策略。
  - `flutter_design.reference_links`：直出参考 GitHub 仓库列表。
  - `flutter_design.doctor`：健康体检，报告 Flutter/Dart SDK 真实路径、上游状态与脱敏诊断。
- 官方 Dart / Flutter MCP 上游工具 14 项（analyze_files, dtd, flutter_driver_command, get_runtime_errors, hot_reload, hot_restart, lsp, pub, pub_dev_search, read_package_uris, rip_grep_packages, roots, vm_service, widget_inspector）在真实 stdio 下成功聚合，总工具数达 22 项。
- 本地资源 8 个：
  - `flutter-design://components`
  - `flutter-design://selection-policy`
  - `flutter-design://reference-links`
  - `flutter-design://skill`
  - `flutter-design://skill/controls-navigation`
  - `flutter-design://skill/pages-layout`
  - `flutter-design://skill/architecture-theme`
  - `flutter-design://mcp/upstreams`
- 本地资源模板与上游资源聚合：
  - 本地模板：`flutter-design://skill/{section}`（支持动态读取任一 Skill 分区文档）。
  - 上游资源统一命名空间映射：`flutter-design+<prefix>://<encoded-upstream-uri>`，消除跨上游 URI 冲突。
  - 完整保留 RFC 6570 模板占位符（如 `{path}`），客户端变量替换后可直接反向路由至上游原 URI。
- 官方 Dart MCP 资源能力与 SDK 限制真实记录：
  - Dart SDK 3.13.4（dart_mcp 1.2.0）在 initialize capabilities 中声明了 `resources: {listChanged: true, subscribe: true}`。
  - 但在无实时运行 Flutter 应用连接（无 live DTD / VM Service 实例）冷启动状态下，官方 Dart MCP 现阶段在 `resources/list` 与 `resources/templates/list` 中实测返回空列表 `[]`（resourceCount 为 0）。
  - 官方 Dart MCP 将静态依赖探索交由 `read_package_uris` 与 `rip_grep_packages` 工具承载，而 resources/read 必须依赖 DTD 动态运行时注入资源。
  - 已使用 SDK 自带的官方 Dart MCP 连接真实 Flutter debug 应用的 DTD：冷启动 Dart 资源数为 0，连接后为 1，资源为 `runtime-errors://0`。通过统一入口的 `flutter-design+dart://runtime-errors%3A%2F%2F0` 读取到 1 段、20,000 字符的真实 Flutter 布局错误内容。
  - 错误由任务自有的测试应用主动产生；读取没有经过模拟上游。公开资源列表与读取结果的 `contents[].uri` 均保留上游命名空间，正文保持原样。
  - 官方实现依据：[`DtdSupport._addVmService`](https://github.com/dart-lang/ai/blob/main/pkgs/dart_mcp_server/lib/src/mixins/dtd.dart) 注册运行时错误资源；无连接时空列表是正常状态。
- 消费者 Roots 双向转发：
  - 遵循标准 MCP 生命周期：仅在接收到客户端 `notifications/initialized` 通知后发起 roots/list。
  - 异步非阻塞调度：长时间运行的工具调用不会阻塞后续客户端 roots 响应或通知。
  - 移除已废弃非规范入站 `roots/list` 别名（返回 -32601 Method not found）。
  - 移除纯文本路径兼容降级：严格校验 RFC 3986 标准 `file:` URI，拒绝非法纯路径。
  - 上游发起的 `roots/list` 请求被正确路由，保留请求 ID 并回传真实消费者工作区根目录。
- 错误信息与凭证脱敏：
  - 使用 `replaceAllMapped` 修复 Dart `replaceAll` 不展开 `$1` 捕获组的缺陷。
  - 实时脱敏 JSON 字段（`apiKey`、`token`、`password` 等）、URL 用户认证信息及 VM Service WebSocket 鉴权令牌。
- 上游进程异常恢复：
  - 上游进程异常退出时立即通知并清空 pending 请求，记录脱敏退出错误，防止超时挂起。
  - 并发启动共享同一个握手过程。stdio 使用 IOSink 的有序写入队列，不在请求之间调用会暂时绑定 sink 的 `flush`，避免上游 Roots / ping 回复与请求并发时触发 `StreamSink is bound to a stream`。
  - 64 个交错上游 Roots 请求全部得到回复，消费者请求读取循环保持可用。

## MCP / Flutter 自动化参考仓库
配置单一来源：command\flutter-design-mcp-upstreams.json

当前参考链接：
1. https://github.com/dart-lang/ai（官方 Dart / Flutter MCP）
2. https://github.com/Arenukvern/mcp_flutter（Flutter MCP Toolkit v3）
3. https://github.com/devstroop/flutter-devtools-mcp（Flutter Devtools MCP）
4. https://github.com/code-growers/flutter_maestro_mcp（Flutter Maestro MCP）
5. https://github.com/leancodepl/marionette_mcp（Marionette Flutter MCP）
6. https://github.com/Osso/flutter-cli
7. https://github.com/andrzejchm/fdb
8. https://github.com/FlutterFlow/flutter_mate
9. https://github.com/flutter/agent-plugins
10. https://github.com/dart-lang/skills

## 当前组件索引（50 项全部列入）
权威来源：skill-package\flutter-app-design\component_index.json
当前工作树实测 50 个 app-owned 组件条目：

Actions (1):
- AppAdaptiveActionMenu

Control (2):
- AppCustomPaintedSignalControl
- AppSliderOverlay

Dialog (2):
- showAppMaterialDialog
- AppMaterialNameDialog

Editor (1):
- AppTextEditor

File (2):
- AppFilePickerButton
- AppMoreWaysToOpenButton

Layout (5):
- AppMasterDetailContentViewport
- AppAdaptiveMasterDetailLayout
- AppVerticalSplitRatioHandle
- AppResponsiveGrid
- AppResponsiveGridItemSizing

List (1):
- AppPagedProjectList

Material (3):
- AppAcrylicMaterial
- WindowsBackdropMaterial
- AppWindowsBackdropController

Media (3):
- AppImageViewerEditor
- AppMusicPlayer
- AppVideoPlayer

Motion (2):
- AppFadeExpandTransition
- AppIndependentPageTransitionsBuilder

Navigation (8):
- AppAdaptiveNavigationBar
- AppAdaptiveConversationSidebar
- AppCategoryBar
- AppContentPageSwitcher
- AppMasterDetailPageRoute
- AppLiquidGlassBottomBar
- AppSidebarLayout
- AppSidebarMasterDetailLayout

Notification (4):
- AppDynamicIslandMessage
- AppToastHost
- AppToastScope
- AppToastController

Page (4):
- AppLiquidGlassPage
- AppMasterDetailPaneHeader
- AppPageHeader
- AppSettingsPage

Progress (2):
- AppCircularCapacityIndicator
- AppWavyProgressIndicator

Selection (3):
- AppAnchoredDropdown
- AppPinnedMultiSelectLayout
- AppAdaptiveMultiSelectActionBar

Shell (2):
- WindowChrome
- AppWindowsShell

Surface (1):
- AppSeamlessCard

Theme (1):
- AppTheme

Web (1):
- AppWebShowcaseServer

Workspace (2):
- AppDetachableSessionRegistry
- AppTabbedWorkspaceController

## Material 选型替代策略
当前明确排除（由自有组件替换）：
- AlertDialog -> showAppMaterialDialog
- DialogRoute -> AppMaterialDialogRoute
- BottomNavigationBar -> AppAdaptiveNavigationBar / AppLiquidGlassBottomBar
- SnackBar -> AppToastHost
- file_picker plugin dialogs -> AppFilePickerButton + AppFileBrowserPlatform

当前明确允许继续使用官方 Material 3：
- NavigationBar
- NavigationRail
- ListTile
- Card
- MenuAnchor
- Slider
- SegmentedButton
- TextField
- SearchBar

## Skill 状态与减重成果
- 根文件：`skill-package\flutter-app-design\SKILL.md`（6133 字节，严格符合 <= 6144 字节上限，全英文）。
- 中文镜像：`skill-package\flutter-app-design\references\SKILL.zh-CN.md`（与根文件 13 个规范分区路由严格对称）。
- 关键重构分区：`references\controls-navigation.md`：
  - 初次从 13,089 字节精简至 9,037 字节；新增滑块语义宿主规则后仍保持按产品语义选型的结构。
  - 彻底剥离 package 内部动画毫秒数、1.14x 缩放、sin/cos 插值、spring 刚度阻尼、具体 dp 像素等实现细节。
  - 全面收敛为“语义 -> 使用哪个公共组件 -> 业务负责什么 -> 禁止什么”契约模式。
  - 保留全部原有 49 个组件的产品交互选型语义，并补充 `AppSliderOverlay`。
  - 自绘文件选择和打开方式保留跨平台禁令：不得静默回退系统 picker；禁止用系统 chooser 冒充应用自绘列表。

## 新建工程自动解决层级色与亚克力的方式

1. 从标准模板 25 创建工程，并按 Initialization 物化工程身份、签名及回执；现有工程可接入 `flutter_design` 公共 package。模板新增公共滑块语义宿主，现有 82 个受管文件。
2. `AppTheme.create` 统一 Material 3 surface/container 角色，直接采用可用的系统动态调色板，使共享规则与 Kotlin 的 Material 3 语义对齐。页面消费共享主题和页面头，不自行推导另一套层级色或给标题栏添加底色。
3. `AppWindowsShell` / `WindowChrome` 提供常驻共享底层背景及透明标题 overlay；`AppWindowsBackdropController` 和公共材质组件负责原生启用结果与渐变进度。页面切换复用这个底层，不在每个页面重新加载亚克力。
4. Windows caption、backdrop、打开方式和应用外浮窗由 `flutter_design_windows` 插件承载。package 的相对 path 依赖经 `pub get` 自动传播到官方插件注册图，标准模板内置同一插件；原生更新后完整重建 Windows。
5. 亚克力只用于主底层背景与导航表面；按钮、卡片、弹窗、菜单和详情内容面保持各自的不透明 Material surface。标题 overlay 继承其下方背景，页面标题统一使用公共页面头。
6. 标准模板 manifest 只更新受管理且仍属于模板的文件；业务自定义保留为 fork。公共组件更新在 package/plugin 层完成，展示应用与下游业务只消费 API。

本地包验证命令：

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1 -SkipRootTests
```

此项目 `publish_to: none`，交付方式为本地 ZIP。门禁实际解压所产 ZIP、生成独立 stock Windows 宿主、执行依赖解析与分析、核对插件解析位置并运行公共组件测试。pub.dev 的 hosted 依赖限制不适用于此交付契约。模板 25 新增滑块后的当前门实测 334 个文件逐字节一致（ZIP 共 354 项，包含目录项），插件从归档内解析、消费者夹具未修改；旧模板 24 的 331 个文件仅为历史计数。

## 桌面滑块无障碍树修复

- 已复现 Flutter 3.47.5 的上游问题 [#190357](https://github.com/flutter/flutter/issues/190357)：官方 `Slider` 放入新路由或弹窗时，增量语义包包含没有父节点的空节点，Windows AXTree 会拒绝更新。只看最终 Dart 语义树或窗口画面无法证明此问题不存在。
- 公共 `AppSliderOverlay` 复用上游的局部 `Overlay.wrap` 方案，使值提示 portal 归属于滑块的局部 overlay；官方 Material 绘制、键盘、拖动、值提示与可调节语义全部保留。没有关闭无障碍，也没有改 SDK。
- 展示页、音乐/视频播放器、图像编辑器的官方滑块共用该组件，标准模板和包导出同步。推入页面、桌面弹窗、键盘调整和拖动显示值提示的回归测试逐包检查节点可达性，全部通过。
- 当前 Windows Release 的实际网格拖动、键盘调整和 Esc 返回产生 0 次 AXTree 错误；增量语义包回归 2/2 通过。UIA 只暴露 Flutter view，MSAA 属性读取未完成，因此没有声称完整读屏软件验收通过。
- 这是 Flutter portal 的专属修复，Kotlin Compose 不增加对应实现。本修复不等于 Windows Explorer 黑屏或所有引擎无障碍崩溃都已解决；正式 Release 仍需当前消费者与平台运行证据。

## 测试与验证证据
- `tool/flutter_design_mcp_server.dart` 代码分析通过：`dart analyze` 0 issues。
- 协议测试：`command\Test-FlutterDesignMcp.ps1`
  - 虚拟上游模式：8 owned tools + 4 aggregated tools + 8 local resources + 3 namespaced upstream resources + 1 consumer root，耗时 0.06s 全部断言通过。
  - 真实上游模式 (`-RealUpstreams`)：官方 Dart MCP 上游成功启动，真实 stdio 聚合 14 项 Dart 核心工具，双向 stdio roots 请求与凭证脱敏全部验证通过。
  - `-RealUpstreams` 中官方 Dart 为真实进程，其他上游仍使用缺失、退出和正常服务夹具，验证故障边界；这不代表第三方服务器均已安装。
- 真实运行验收：`command\Test-FlutterDesignMcpRuntime.ps1` 使用项目的实际上游配置，实测共 22 个工具（8 自有 + 14 官方 Dart），连接 DTD 后 1 个官方资源、1 段读取内容、20,000 字符；资源 URI 在返回内容中保持命名空间。运行错误异步到达时，读取最多等待 10 秒，本次第 6 次读取取得内容。
- 最终证据（位于交付工作树，不打入发布归档）：
  - `.tmp/mcp-fixture-final-20261013.log`：命名空间、RFC6570 模板、64 次 Roots、异常退出和脱敏回归通过。
  - `.tmp/mcp-official-final-20261013.log`：官方 Dart stdio 工具聚合通过。
  - `.tmp/mcp-runtime-current-20261013.json`：真实官方 DTD 资源列出与内容读取通过。
  - `.tmp/root-tests-slider-overlay-20261013.log`：当前根测试 316/316 通过。
  - `.tmp/root-analyze-slider-overlay-20261013.log`：完整分析 0 issues。
  - `.tmp/windows-slider-native-report.json`：当前原生滑块交互 0 AXTree 错误，保留读屏验收限制。
  - `.tmp/web-runtime-slider-20261013.json`：新浏览器会话首帧、鼠标/键盘滑块、返回、设置页与桌面弹窗通过，0 errors；Skwasm 单线程与 Noto 缺字共 2 项警告保留。
  - `.tmp/package-gate-slider-20261013.log`：当前模板 25 ZIP 的真实独立消费者门禁通过，334 个文件逐字节一致，夹具未修改。
  - `.tmp/installed-skill-slider-20261013.json`：安装 Skill 前向同步完成，50 个组件、模板 25、82 个受管文件零漂移。
  - `.tmp/android-runtime-slider-20261013/report.json`：最新原签名 4043 APK 的网格拖动、横竖屏状态保留和视频时间轴/音量交互通过，0 fatal/overflow；已恢复旋转设置与任务自有模拟器停机状态。

当前三平台 Release 已构建：Windows 93.5 秒、Android 125.4 秒、Web Wasm 112.4 秒。Android 三 ABI 已去除调试段、完成 16K 对齐并以原签名通过 v2/v3 验证；最新 APK 的受影响运行流程已补验。已验证的旧光学与运行证据仅用于代码未改变的对应范围。浏览器警告、完整读屏检查限制与仅使用现有 MuMu 0 的范围均保留在对应报告中。

协议和运行时复验：

```powershell
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1 -RealUpstreams
# 先运行带已知布局错误的任务自有 Flutter debug 应用，并读取 --print-dtd 给出的地址。
pwsh -NoProfile -File command/Test-FlutterDesignMcpRuntime.ps1 -DtdUri $dtdUri -RestartRuntime
```

`-RestartRuntime` 会通过官方工具重启所连接的测试应用，用于在监听建立后产生已知错误；普通读取可省略此参数。健康应用的错误资源可能返回空内容，本门禁要求已知错误夹具提供非空内容。报告只保留计数与资源元数据，不保存 DTD 鉴权地址或原始错误正文。
- 模型与推理环境分析：
  - 经排查，`google/gemini-3.8-flash-high` 属于由本地代理在模型别名层直接绑定 high thinking 的路由配置。
  - 在 `dsh-suite.patch.yml` 中该模型未声明 `reasoningEfforts` 选项映射，因此传递 explicit 参数 `--reasoning high` 会触发 `unknown reasoning effort high` 报错。
  - 在 `dsh-models.mjs` 中设置 `reasoning: null` 可避免非法传参，模型底层依然保持 fixed-high 思考输出，无隐式降级，无秘钥暴露风险。

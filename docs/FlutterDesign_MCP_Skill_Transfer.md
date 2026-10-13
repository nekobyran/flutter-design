# FlutterDesign MCP / Skill 强化转交文档

## 项目
本地项目：D:\vibecoding\project\flutter-design

本次已验证并发布的源码工作树：`D:\vibecoding\project\flutter-design\verification\nav-motion-rebased`。以下相对路径和复验命令均以此工作树为基准。用户指定的主项目同名文档同步保留。

远端 `main` 已包含 Flutter v1.4.1 的基础交付提交 `5c2b945`、Kotlin 补充修复 `565b719` 和对应文档提交 `ed4150f`。本次修订以 `ed4150f` 为源码基线；后续文档提交不改变 v1.4.1 二进制的身份。主项目本地 `main` 仍停在较早提交且有其他线程的 staged / unstaged 修改，不能直接把它当成发布源码，也不能通过 reset、clean、stash 或覆盖整树来消除差异。本地启动脚本的 `command/flutter-design-active-source.json` 指向交付树；该指针不随发布归档分发，MCP 启动时应显式指定 `-ProjectRoot`。

## 本次目标与验收状态（2026-10-13）

- 已完成 MCP 的 Tools、Resources、ResourceTemplates、消费者 Roots 聚合，以及 components / reference_links / doctor 三个直接查询工具。
- 已完成 Skill 选型规则减重，索引现有 50 个组件（新增官方滑块的公共语义宿主）；根文件维持英文、13 个规范分区和 6144 字节上限。
- 已完成官方 Dart 的真实运行时资源验收：实际 Flutter 应用连接 DTD 后，从统一 MCP 列出资源并读回真实内容；协议夹具与真实运行证据分别记录。
- 已完成模板 25 本地交付 ZIP 的独立消费者验证：334 个文件逐字节一致，实际解压后完成依赖解析、分析、插件来源核对与公共组件测试；Windows 原生能力通过传递插件依赖自动注册，消费者无需复制 runner 桥。
- 已将安装中的 Flutter Skill 同步到 50 个组件、模板 25：82 个受管文件零漂移，模板 ZIP 135 项；仅传播已确认的上游改动，旧 runner 桥已迁入插件。
- FlutterDesign **v1.4.1 已正式发布**，版本 `1.4.1+43`，11 个原始运行与源码交付附件均为 uploaded；不是 draft 或 prerelease。本文另作为后续转交附件提供，不改变原始二进制验收范围。发布地址：https://github.com/nekobyran/flutter-design/releases/tag/v1.4.1 。当前证据表有 26 个门项，均记录 PASS；具体范围和限制以对应报告为准，不能扩展为整机问题或完整读屏验收。
- 本次转交文档目标包含：准确交代已交付状态、下游复用方式、初始化机制、真实验证范围以及接手步骤。Windows 黑屏 / 任务栏消失和 API Reconnecting 作为独立未完成目标保留，不随 FlutterDesign 发布而关闭。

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

1. 从标准模板 25 创建工程，并按 Initialization 清单物化工程身份、签名及回执；现有工程可接入 `flutter_design` 公共 package。模板新增公共滑块语义宿主，现有 82 个受管文件。初始化由 Skill 指导执行模板物化和适用验证，不存在名为 `Initialize-FlutterProject.ps1` 的通用一键初始化脚本；模板自身 baseline 不能冒充新项目完成回执。
2. `AppTheme.create` 统一 Material 3 surface/container 角色，直接采用可用的系统动态调色板，使共享规则与 Kotlin 的 Material 3 语义对齐。页面消费共享主题和页面头，不自行推导另一套层级色或给标题栏添加底色。
3. `AppWindowsShell` / `WindowChrome` 提供常驻共享底层背景及透明标题 overlay；`AppWindowsBackdropController` 和公共材质组件负责原生启用结果与渐变进度。页面切换复用这个底层，不在每个页面重新加载亚克力。
4. Windows caption、backdrop、打开方式和应用外浮窗由 `flutter_design_windows` 插件承载。package 的相对 path 依赖经 `pub get` 自动传播到官方插件注册图，标准模板内置同一插件；原生更新后完整重建 Windows。
5. 亚克力只用于主底层背景与导航表面；按钮、卡片、弹窗、菜单和详情内容面保持各自的不透明 Material surface。标题 overlay 继承其下方背景，页面标题统一使用公共页面头。
6. 标准模板 manifest 只更新受管理且仍属于模板的文件；业务自定义保留为 fork。公共组件更新在 package/plugin 层完成，展示应用与下游业务只消费 API。

模板版本以 `standard_template_manifest.json` 和 `.flutter-app-design-template.json` 为准，交付树当前均为 25。`references/initialization.md` 的模板标记和回执 JSON 示例已对齐到 25，并明确执行时读取实际 metadata；安装 Skill 同步。保留中的旧主树 manifest 为 13，其示例只前向对齐到本树的 13，没有覆盖旧主树的其他差异。新建工程和当前验证使用本文指定的交付树。回执协议仍为 `schemaVersion: 1`、`skillMarker: flutter-app-design@init-1`，只有实际检查通过、身份物化、适用签名物化后才能写 `state: complete`。

这里的“自动解决”指模板已接线共享主题、背景宿主和平台插件，下游使用标准壳和公共组件即可继承这些实现。系统调色板是否可用、原生材质是否成功启用仍由运行环境决定；浏览器和 Android 的演示不构成 Windows 原生亚克力验收。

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
- 这是 Flutter portal 的专属修复，Kotlin Compose 不增加对应实现。当前消费者和平台运行证据已用于 v1.4.1 发布；本修复不等于 Windows Explorer 黑屏或所有引擎无障碍崩溃都已解决。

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

上述最后三项描述已检查的脚本配置，不构成当前请求链健康证明。两个 OpenCode Go 路由此前生成请求返回 `429 / GoUsageLimitError`；后续官方 usage 查询均为 HTTP 200，但两个独立账户的月窗口均为 100%、`rate-limited`，不是生成调用健康。两路重置时间分别为 UTC `2026-11-02T10:59:17Z` 与 `2026-10-27T14:37:36Z`，不继续对它们发送生成请求。另一个同模型备用路由的实际 Responses 调用为 403，也不能用模型列表 200 代替验收。

2026-10-13 12:34 的 Gemini 真实 SSE 验证仍为 FAIL：普通、思考和工具请求均 HTTP 429，错误码 `provider_retry_after`，首个请求要求等待约 86,081 秒。证据为 `D:\vibecoding\project\codex-cockpit-guard\verification\gateway\current-routing-audit-20261013\gemini-after-reboot-1227.json`；其中没有成功工具调用。当时验证器在第一轮 429 后仍发出后续请求，这个本地缺陷已在 [guard v1.0.16](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.16)、源码 `565d4ea` 修复：普通或思考请求 429 后停止该模型后续生成，记录 skipped 并保留 FAIL；其他独立模型继续验证。

真实 localhost HTTP / SSE 回归 5/5 通过：首请求 429 只发 1 个 POST，思考请求 429 只发 2 个 POST，第二个普通请求 429 也停止余下请求；健康路径保留 4 个 POST、思考事件、函数调用和工具回传，另一个健康模型继续完成。修复前相同用例实际观察到多余 POST，修复后满足上述计数。报告为 `D:\vibecoding\project\codex-cockpit-guard\verification\gateway\current-routing-audit-20261013\sse-rate-limit-regression.json`，Python 编译检查通过；发布脚本还通过 31 个 PowerShell 文件语法门及 131 个 JSON 解析门。本次回归未调用受限供应商，不意味着其额度恢复或实际请求链已健康。

guard 的 [v1.0.15](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.15)、源码 `650e748` 已为 44 的 Chat 上游配置直接加载函数定义和 Responses Lite，当前 v1.0.16 保留这些改动及 v1.0.13 的限流分类修复。本轮原生 44 子代理实际仍在工具注册阶段返回 `unsupported_tool`（Responses `tool_search`），重试一次后同错；这不能冒认为已恢复，也不能归类为供应商额度或源码错误。11 / 22 无可用执行输出时只记执行未完成，不虚构失败次数；执行句柄消失后专家接手了本次局部修复。最新用户规则为快速子代理 11 / 22 / 44 / Gemini、high 思考，失败重试一次后换模型；叶子代理不得派生。

## 下游消费与接手命令

### 现有工程接入公共 package

工程根目录已存在且 `pubspec.yaml` 有效后，运行已提供的入口；这里 `$consumerRoot` 应赋值为用户实际业务工程目录：

```powershell
$sourceRoot = 'D:\vibecoding\project\flutter-design\verification\nav-motion-rebased'
pwsh -NoProfile -File "$sourceRoot/command/Update-FlutterDesign.ps1" -ProjectRoot $consumerRoot -DryRun
pwsh -NoProfile -File "$sourceRoot/command/Update-FlutterDesign.ps1" -ProjectRoot $consumerRoot
```

业务代码使用公共入口 `import 'package:flutter_design/flutter_design.dart';`，消费 `AppTheme`、`AppWindowsShell`、标准页面 / 导航 / Toast / 弹窗 / 网格等组件。只接业务模型与回调；不要在展示应用或业务页面重写包内材质、布局、拖动条或动画逻辑。该入口建立本地 path 依赖并升级依赖解析；它不会为任意现有业务页面自动重写 Widget Tree。原生插件更新需完整 Windows 重建，hot reload 不足以更新 C++ 宿主。

### 标准模板工程更新

从发布的标准模板归档物化新工程后，按初始化清单完成唯一身份、签名与回执。对于已有模板工程，先查看 ownership 更新计划，再应用：

```powershell
pwsh -NoProfile -File "$sourceRoot/skill-package/flutter-app-design/tools/update_standard_template.ps1" -Root $consumerRoot -WhatIfOnly
pwsh -NoProfile -File "$sourceRoot/skill-package/flutter-app-design/tools/update_standard_template.ps1" -Root $consumerRoot
```

更新器按 manifest 和 ownership 管理文件；已 fork 的业务自定义保留。缺失旧版本 provenance 时，使用该脚本的 `-BaselineTemplateRoot` 或 `-BaselineReleaseTag` 提供真实基线，不能从旧备份覆盖当前工程，也不能把未知文件冒认受管文件。公共 package 的更新和模板受管文件传播是两个明确入口。

### MCP 接入与复验

```powershell
pwsh -NoProfile -File "$sourceRoot/command/Invoke-FlutterDesignMcp.ps1" -ProjectRoot $sourceRoot
```

此命令是长期运行的 stdio MCP 服务，由 MCP 客户端管理进程和协议输入输出，监听使用无界面终端。先调用 `flutter_design.doctor` 核对 SDK 和上游，再用 `flutter_design.components` 选公共组件，`flutter_design.reference_links` 查询已有开源参考。官方 Dart 资源依赖真实 DTD 连接；无运行实例时资源为空是正常情况。第三方参考仓库列表不等于全部第三方 MCP 已安装。

## 仍待解决的目标与下一步

| 目标 | 当前结果 | 接手行动与证据边界 |
| --- | --- | --- |
| FlutterDesign MCP / Skill / package / 模板转交 | v1.4.1 正式交付，本文修订已消除“等待发布”旧状态 | 以交付树源码和对应平台报告为准；本地证据在 `.tmp`，不会作为源码归档中的运行时依赖 |
| 老线程改动恢复 | 导航、Toast、桌面贴顶弹窗、网格尺寸与目录入口等已进入公共实现及演示 | `.tmp/branch-integration-current-20261013.json` 证明当时已提交分支历史已合入；不能据祖先关系断言主树所有未提交修改均已交付 |
| Windows 黑屏 / 任务栏消失 / 异常重启 | **未闭环，已有新 BugCheck 证据** | 10-13 12:20:15.5 启动，12:20:17 Kernel-Power 41 的 BugcheckCode=257，即 `0x101 CLOCK_WATCHDOG_TIMEOUT`，P4=0xc 指向逻辑处理器 12；尚未确认 P/E 核拓扑。同期 volmgr 46 / 161 表明转储初始化及写入失败。启用小型转储与日志后仍没有新 dump，不能据此归因 Flutter、某驱动或 Intel 退化。继续建立可用 dump 捕获并按微软调试建议分析 |
| API Reconnecting / 429 | **本地验证器缺陷已修，外部请求链仍未闭环** | guard 已正式 v1.0.16，429 后停止该模型生成的真实 localhost 回归 5/5 通过；两 Go 月额度满，Gemini 12:34 真实生成仍 429，原生 44 仍有工具注册拒绝。继续分别验证协议适配和恢复额度后的完整 SSE / 思考 / 工具回传。尚未证明轻量 shell 读取命令导致断线；不使用探针 200 或旧数据库记录代替 |
| 完整 Windows 读屏 | 未完成完整 UIA / MSAA 读屏验收 | 已验证 Slider 增量语义包及原生拖动 / 键盘 / 返回 0 AX 错误，另补真实读屏软件验收才可扩大结论 |
| 初始化模板示例版本 | 交付树与安装 Skill 的示例已对齐 25，执行时读取实际 metadata | 已发布 v1.4.1 归档保持原交付身份；不伪造回执。旧主树仍保留自身 manifest 13，不能直接当作当前模板入口 |
| Kotlin 比例条密度语义 | 完整目标核对发现 v1.4.1 的 24dp 文档对应实现实际限幅 24px；修复已补充正式发布 | 通过 `LocalDensity` 将 24dp 限幅和 8/32dp 键盘步长转换为 px，密度变化更新拖动处理器。当前 Android/Compose 夹具编译与 lint 通过，0 错误、20 警告保留；编译字节码确认密度转换，不冒认物理设备手势验收 |

共享控件的 Kotlin 规则、23 个 widget sources 验证与 24 源文件编译已有证据；Flutter portal、Windows native shell 和桌面亚克力不强行同步到 Kotlin。Web 的 Skwasm / Noto 警告及 Android 仅 MuMu 0 的范围保留，不扩展为所有浏览器或物理设备通过。

### 当前 Windows 证据与具体接手方案

- 当前硬件为 Intel i5-13600KF、14 核 / 20 逻辑处理器，SMBIOS 主板字符串为 `CVN B760M FROZEN WIFI D5`。已找到官方 D5 V20 型号页 919；刷写前仍需确认实物修订号。BIOS 日期为 2022-12-06，AMI SMBIOS 字符串为 `5.27`，不能将它与厂商发行编号直接比较；当前及前一微码均为 `0x107`。
- 微软 [0x101 文档](https://github.com/MicrosoftDocs/windows-driver-docs/blob/staging/windows-driver-docs-pr/debugger/bug-check-0x101---clock-watchdog-timeout.md) 说明该错误是辅助处理器未及时处理预期时钟中断，P4 是挂起处理器索引。取得实际 dump 后使用 `!analyze`、`!pcr`、`!prcb`、`!irql` 等分析；目前只有事件参数，尚不能确认挂起代码。
- C 盘 pagefile 为 32,768 MB。CrashDumpEnabled=3、LogEvent=1、AutoReboot=0，小型转储目录为 `D:\vibecoding\project\flutter-design\build\crashes\kernel`，当前 dump 数为 0。`DumpStack.log.tmp` 存在且为 12,288 字节，只读打开被拒绝；未修改 ACL 或驱动。完整 DISM ScanHealth 已 exit 0，只证明组件库未发现损坏。
- 已通过 [七彩虹精确型号官方页](https://www.colorful.cn/home/DownLoadInfo?id=919&mid=84) 取得 BIOS 1016（2025-10-23）官方 ZIP，28,272,561 字节、14 个条目，能正常打开。包内包含型号一致的 BIN / CAP、EFI 文件、`startup.nsh` 和两份 PDF 教程；已只读检查目录、脚本及教程，没有执行 EFI。官方 1015 明确包含 `0x12F`，1016 发行说明只列新 UI / APO，尚未确认包内微码，不能写成已经升级。
- 1016 发行说明要求 UEFI DOS 更新并禁止刷回旧 UI BIOS。包内快速教程要求把 EFI 文件夹置于 FAT32 U 盘根目录，关闭 ME 写保护后保存，再从 F11 选择 UEFI U 盘；进入 Shell 会自动开始写入。固件写入及重启需最终明确批准；当前未准备 U 盘、未启动刷写介质、未执行更新。批准前先确认实物型号与可用介质，批准后按官方教程完成，再核对 BIOS / 微码、转储捕获及真实工作负载是否复现。旧固件是维护缺口，不等于已证明黑屏根因。

验证器 429 停止请求已交付。下一步优先级为：原生工具协议验证 → dump 捕获与系统根因取证 → 获批准后执行官方固件维护并复验。文档转交完成与上述运行问题闭环分别记录；不通过降低性能、强制蓝屏或压力测试代替根因处理。

发布与接手证据补充：

- `.tmp/github-release-v141-20261013.json`：正式 Release 和 11 个附件状态；发布地址可实时核对。
- `.tmp/gate-evidence-v1.4.1.json`：当前 26 项门与逐项报告路径。表中的早期恢复记录和 `sourceFreeze` 历史说明不能覆盖后来正式发布事实。
- `.tmp/windows-runtime-optical-final-20261013.json`：实际窗口统一标题背景、导航延伸、详情圆角、比例极限及松手 / 返回缩小、Toast、桌面弹窗与玻璃效果。
- `.tmp/kotlin-shared-current-20261013.json`、`.tmp/recovery-kotlin-compile-fresh-evidence.log`：共享控件同步与编译范围。
- `.tmp/transfer-doc-final-status-20261013.json`：本次轻量系统采样、实际路由限流分类及文档修订验证；不保存密钥或原始鉴权数据。
- `.tmp/shell-crash-20261011/system-restarts-current-20261013.json`：已知非正常重启事件；旧 Explorer 转储只用于其对应历史崩溃。
- `.tmp/kotlin-split-density-20261013.json`：本次 Kotlin 密度修复、当前编译 / lint、资产传播和补充发布状态；旧 v1.4.1 的运行证据继续只覆盖其对应实现。
- `.tmp/hardware-watchdog-20261013/current-evidence.json`：当前硬件、微码、12:20 的三个系统事件、页文件与小型转储配置的实际读回。
- `.tmp/hardware-watchdog-20261013/firmware-source.json`、`.tmp/hardware-watchdog-20261013/archive-entries.json`、`.tmp/hardware-watchdog-20261013/firmware-review.json`：官方 1016 来源、成功下载状态、包目录及可审查更新方案；没有固件执行或根因已解决的声明。

Kotlin / Skill 补充正式发布：[Kotlin Design density correction (2026-10-13)](https://github.com/nekobyran/flutter-design/releases/tag/kotlin-design-density-20261013)，源码 `565b719`，3 个附件：34 文件的 Kotlin Skill ZIP、更新的 Flutter 初始化说明、当前验证报告。另修复打开方式注册表的 API 23 可用性和独立页面转场缩进；没有降低 lint、提升 minSdk 或改动 Flutter 运行时源码。原 v1.4.1 的 Flutter 二进制及运行证据保持其原身份。

整体任务保持进行中。接手者优先推进有实际证据的未闭环问题；不要因为文档、Flutter Release 或 NekoCommunity 启动优化已交付而关闭 Windows / API 目标。

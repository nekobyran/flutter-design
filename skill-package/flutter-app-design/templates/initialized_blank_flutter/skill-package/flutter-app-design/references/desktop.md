# 桌面端

> 规则类型：**持续适用**。原生窗口壳、标题栏、DPI 与默认窗口的一次性配置由 `initialization.md` 完成；以下契约在后续所有桌面端修改中持续有效。

- **窗口/顶栏持续契约：**已初始化工程统一复用 `AppWindowsShell` + `WindowChrome` + 原生 `windows_shell_contract.h`，业务 App 只接入标题/图标、顶层 transient 关闭处理和最终业务 `onRootEscape`，禁止每个页面重写窗口壳。Windows 保持标准 `WS_OVERLAPPEDWINDOW` 样式以保留系统窗口语义，并在 DWM 首次处理后通过 `WM_NCCALCSIZE`、`WM_NCACTIVATE`、`WM_NCPAINT`、`WM_NCUAHDRAWCAPTION`、`WM_NCUAHDRAWFRAME` 抑制可见系统 caption/frame；`WindowChrome` 的唯一根背景从窗口顶部真实铺满，透明 caption overlay 直接继承该背景。导航与页面背景从窗口 y=0 铺满，窗口壳不裁剪顶部背景也不下移 Navigator；MediaQuery 注入顶部安全区，由导航内部 SafeArea、AppBar 或页面头只给文字和交互消费一次。桌面导航保留 Material navigationSurface 层级色，标准设置页和主从页面的各 pane 背景均延伸到顶栏；透明 caption 自然继承下方表面，禁止给整页或整个 pane 包顶部 SafeArea。页面不得再添加 caption 高度占位、另涂标题栏层级色或横向分割线。唯一例外是自有桌面弹窗：其 `showAppMaterialDialog` 路由表面可覆盖 caption 至窗口 y=0，内容安全区由弹窗自身消费；其他页面内容仍不得越过顶栏安全区。
- **原生窗口几何：**标题栏、caption hit region、resize border、默认/最小窗口尺寸等属于初始化后的原生 shell token；业务页面不得自行复制。若修改这些 token，必须同时更新 Dart/native 契约和对应测试。
- **命中顺序：**缩放边缘 → 系统 caption 按钮 → Flutter 交互区 → 空白可拖动区 → 普通客户区；视觉区与命中区保持一致，并保留系统菜单、Snap、双击最大化、拖拽和缩放边缘语义。
- **键鼠等价：**主键单击等同移动端轻触；桌面右键、`Menu` 与 `Shift+F10` 等同移动端长按，并调用同一个业务 Intent/Action。只对声明了上下文动作的控件启用，不覆盖文本选择、拖动、窗口缩放或系统菜单；hover 只显示状态，不触发动作。
- **Acrylic/Mica：**平台初始化并得到原生成功结果后才能启用材质。失败、高对比度、远程桌面或 composition 不可用时恢复不透明 surface。Flutter 客户端只使用统一的 `AppMaterialSurfaceTokens` / `AppSurfaceHierarchy`，页面不得手写 screenshot 色值或各自维护 alpha。材质背景、标题 overlay 和 DWM 能力变化的重新应用都属于共享 shell/theme 层。
- **文字：**启动及主题/DPI/语言变化后验证字体与 glyph。业务字体缺字时中文仅回退“微软雅黑”(`Microsoft YaHei`)，集中在 TextTheme/加载层声明，只替换缺失 glyph，不改字号、字重、行高或布局；仍失败时记录诊断并用 Flutter 系统 fallback 保证可读。
- **DPI：**原生层使用 Flutter/Win32 DPI helper 做 logical↔physical 转换，并处理 `WM_DPICHANGED` 推荐 rect；Flutter route/layout 只使用逻辑尺寸和共享 pixel-snap 能力，不在页面添加任意 scale factor 纠偏。
- **桌面密度：**桌面观感由 FlutterDesign package 的共享主题、导航和自适应网格统一维护。业务层直接使用 `AppTheme.create`、`AppAdaptiveNavigationBar`、`AppCategoryBar` 与 `AppResponsiveGrid`，不得自行缩放字体/控件，也不得在技能或页面复制侧栏宽度、图标尺寸、圆角、密度比例、网格断点或解析函数参数；需要调整时直接修改 package 组件及其测试。桌面导航侧栏需要可调宽度时打开 `AppAdaptiveNavigationBar.sidebarResizable`：拖动范围（`sidebarResizableMinWidth`..`sidebarResizableMaxWidth`）、1:1 拖动、越界阻尼与弹簧回位都归 package，宿主只负责通过 `initialSidebarWidth` / `onSidebarWidthChanged` 记住用户选择。桌面选中高亮与一级分类下划线的直接拖动、实时切换、长按放大/释放恢复、边界约束、鼠标滚轮切换和 Flutter Material 3 `TabIndicatorAnimation.elastic` 参数同样归 package，宿主不得为导航项或分类项另加拖拽层、滚轮监听或复制弹性参数。
- **Esc：**由 `AppWindowsShell` 内的 `AppEscapeDispatcher` 统一绑定。消费顺序为顶层 transient 菜单/浮层 → Navigator 顶层 Dialog/独立路由 → 当前控件本地取消 → `onRootEscape` 内业务导航回退 → 根路由停止。一次只消费一层，绝不通过 Esc 退出进程。
- **应用外灵动岛消息：**业务使用 `AppDynamicIslandMessage` + `AppDynamicIslandMessagePlatform`，不得在桌面平台文档或业务页面复制 package 内部几何、spring、偏移或时序参数。Windows adapter 使用独立透明 topmost tool window，不改变主窗口尺寸或层级，不抢前台焦点；透明区域 hit-test 穿透，仅实际岛体区域可点击。浮窗按目标显示器和 DPI 定位，关闭后不得留下 taskbar、Alt-Tab 或隐藏焦点窗口。
- **文件“更多方式打开”：**业务使用 `AppMoreWaysToOpenButton` / `AppOpenWithPlatform`。Windows adapter 通过 Shell association API 获取真实 handler，handler id 对业务保持不透明；用户选择后定向调用对应 handler。禁止只查默认关联、扫注册表猜应用、硬编码可执行路径或弹系统 Open With 窗口冒充应用自有列表。
- **标签页/多窗口 ownership：**可拆分标签由 package 层稳定 tab/session/host identity 管理，不把 `Widget`、`BuildContext` 或窗口插件句柄当作可转移业务状态。拖出窗口遵循 package 已实现的两阶段 ownership transaction、reserve/attach/rollback/veto/dispose 语义；业务调用方不得复制 transaction 状态机或其内部窗口参数。修改 ownership 行为时直接修改 package controller/host adapter 并补完整回归测试。

- **材质切换渐变：**使用公共 `AppWindowsBackdropController` 和 `materialAnimation` 接线；共享240ms进度只改变背景绘制。先确认原生材质再渐显，先完成不透明覆盖再释放原生材质；原生关闭尚未返回时禁止提前揭开覆盖。快速反向切换从当前进度继续，原生拒绝/合成不可用保持不透明；减少动效直接收敛，不把普通组件或整页内容放进全局Opacity。

# Desktop

> Rule class: **ongoing**. Native shell/title-bar/DPI/default-window provisioning is performed once by `initialization.md`; the contracts below remain active on every desktop change.

- **窗口/顶栏持续契约：**已初始化工程统一复用 `AppWindowsShell` + `WindowChrome` + 原生 `windows_shell_contract.h`，业务 App 只传 `title/titleIcon`、顶层 transient close handler 和最终业务 `onRootEscape`，禁止每个项目/页面重写一套窗口壳。持续保持 32dp 自绘顶栏、46dp caption 按钮、caption channel 与 DWM 圆角 token 一致；普通窗口使用 Windows 11 `DWMWA_WINDOW_CORNER_PREFERENCE` 圆角，最大化时取消外圆角，恢复时重新启用。默认窗口语义保持 `1301×855dp`、工作区居中且逐轴 clamp。自绘顶栏与正文使用连续 surface，禁止额外 `Divider`、bottom border 或其他横向分割线。右上保留最小化/最大化或还原/关闭三个原生命中区，并保留系统菜单、Snap、双击最大化、拖拽和缩放边缘；视觉与 native hit-test 必须同 token。
- **命中顺序：**缩放边缘 → 三个系统按钮 → Flutter 交互区 → 空白可拖动区 → 普通客户区；视觉区与命中区一致。
- **键鼠等价：**主键单击等同移动端轻触；桌面右键、`Menu` 与 `Shift+F10` 等同移动端长按，并调用同一个业务 `Intent/Action`，菜单分别锚定指针或触点且执行结果一致。仅对声明了长按/上下文动作的控件启用，不覆盖文本选择、拖动、窗口缩放或系统菜单；hover 只显示状态，不触发动作。
- **亚克力：**平台初始化且原生返回成功后才持久化开关，请求串行去重。启用时应用系统 Acrylic/backdrop、DWM frame 全窗口延伸并隐藏重复 glyph；Flutter root/canvas/Scaffold/AppBar 透明，各级 surface alpha 约 .42/.52/.62/.72/.82。禁用、失败、高对比度、远程桌面或 composition 不可用时恢复不透明 `surface` 和系统控制；主题、DPI、激活、最大化、composition 变化后重应用。
- **文字：**启动及主题/DPI/语言变化后验证字体与 glyph。业务字体缺字时中文仅回退“微软雅黑”(`Microsoft YaHei`)，集中在 TextTheme/加载层声明，只替换缺失 glyph，不改字号、字重、行高或布局；仍失败则记录诊断并用 Flutter 系统兜底保证可读。
- **Esc：**由 `AppWindowsShell` 内的 `AppEscapeDispatcher` 统一绑定 `LogicalKeyboardKey.escape`，页面不得各自新增根级 `CallbackShortcuts`。消费顺序固定为：顶层 transient 菜单/浮层 → `Navigator` 顶层 Dialog/独立路由 → 根路由上的输入法候选、组合输入、`EditableText` 等控件本地取消 → `onRootEscape` 内的当前分类/主导航逐层回退 → 根路由停止。一次只消费一层，绝不关闭窗口或退出进程；退出只能由关闭按钮、系统关闭命令或明确退出动作触发。
- **文件“更多方式打开”：**Windows 应通过 Shell association API `SHAssocEnumHandlers` 获取目标扩展名的真实 `IAssocHandler` 集合，以 `GetName` 结果作为不透明 handler id、`GetUIName` 作为显示名；用户选中后为同一文件构造 `IDataObject` 并调用匹配 handler 的 `IAssocHandler::Invoke`。禁止只查默认关联、直接扫注册表猜应用、把可执行路径硬编码成候选，或弹系统 Open With 窗口冒充应用自用列表；COM 由 runner 既有 STA 初始化负责，桥接生命周期与 Flutter engine 同步释放。

# 控件与导航

> 规则类型：**持续适用**。首次结构配置属于 `initialization.md`。

## Package 优先规则
- 生成或选型前先读取 `component_index.json` 和 `package:flutter_design/flutter_design.dart` 的公共导出。已经由 FlutterDesign package 提供的自有组件必须直接使用公共 API；业务页面只提供业务模型、受控状态、回调和宿主能力，不复制 `assets/` 源码，不重新实现组件内部布局、动画、断点、默认尺寸或其他实现参数。
- 只有组件本身尚未覆盖的产品语义才写在业务层。需要改变 package 组件视觉/动效/几何时，应修改组件本身及其测试，而不是在技能文本或某个页面里覆盖一套参数。
- 被自有组件替换的 Material 弹窗、旧底栏、文件选择器入口不得作为并列推荐；Material 标准控件仍用于未被替换的普通表单、列表、Slider、Chip、Menu、TextField 等场景。

## 展示应用规范
- 顶层固定为“控件 / 页面 / 动画 / 插件 / 规则”五个入口。“控件”只展示可点击控件目录卡片；“页面”集中展示标准页面骨架和会拥有整页骨架的自有组件；“动画”集中展示独立页面转场、同路由替换、弹窗、侧边栏运动、无缝卡片、灵动岛与 Toast 等完整动效；“插件 / 解决办法”用同一卡片目录说明亚克力材质、自绘顶栏、Windows 字体与 DPI、Material 层级色、Web 启动、移动 Web 手势及相关插件；“规则”按 canonical skill 分区切换并直接显示对应中文技能说明。页面、动画和插件卡片必须复用同一响应式卡片网格与卡片视觉，不允许退回横向长列表或把完整页面预览塞回“控件”。
- 会拥有或改变页面骨架的控件必须让测试 route 本身成为真实全屏页面并直接使用完整 viewport，禁止再套固定高度画布、横向滚动画布、maxWidth demo card 或其他“缩小版页面预览”。
- **整页组件与目录卡片：**由 FlutterDesign package 自有并拥有完整页面骨架的 canonical 整页组件，可以既是“页面”分类中的全屏 route，又在“控件”目录中拥有自己的直接目录卡片，无需为进目录而拆出任何简化预览。这类卡片点击后进入的就是该组件自己的真实全屏 route（完整 viewport、`AppPageHeader`、真实导航与状态），不使用缩小画布，也不改变“页面 / 动画”的分类归属：组件仍按“页面”或“动画”归类说明其页面语义，卡片只是“控件”入口的直达链接。目录卡片与页面卡片继续复用同一响应式卡片网格与卡片视觉，并保持“自有”标签。
- FlutterDesign 自有封装控件必须在目录卡片和测试页显示醒目的“自有”标签；Material/平台标准控件不得冒充自有。

## 导航与页面头
- **主导航：**直接使用 `AppAdaptiveNavigationBar`。移动竖屏、移动横屏和桌面端的导航呈现由 package 统一负责；业务只保持同一导航语义与页面状态。技能文本不再列出该组件的构造参数或默认值。侧栏与内容区之间不额外画 `VerticalDivider`、边框或伪分割线。桌面侧栏需要用户调整宽度时打开组件的 `sidebarResizable`，拖动条、hover/focus/drag 状态、最小/最大宽度与键盘步进都由 package 提供，业务不得自造分割条或宽度状态。
- **液态玻璃底栏：**产品需要 FlutterDesign 自有液态玻璃底栏时，页面骨架使用 `AppLiquidGlassPage(body:, bottomNavigationBar: AppLiquidGlassBottomBar(...))`：底栏作为该页面的 `bottomNavigationBar` 传入，由唯一且常驻挂载的页面本体充当实时背景，供玻璃折射真实页面内容。只使用 package 公共 API（`package:flutter_design/flutter_design.dart` 导出），不复制、不重写组件内部布局、材质、形变与动效参数。液态玻璃材质仅限导航表面，页面正文与其他普通内容不得使用。
- **聊天/工程侧栏：**直接使用 `AppAdaptiveConversationSidebar`，不要拆成多个相似组件。`chat` 与 `project` 两种形态、宽屏主从和窄屏独立详情均由 package 组件统一负责；技能文本不再列出其构造参数。
- **标准路由型主从：**使用 `AppAdaptiveMasterDetailLayout` 作为并列几何容器，独立详情 route 使用 `AppMasterDetailPageRoute`；主从业务选择语义与路由协调遵循 `pages-layout.md`。可调整双栏比例时直接使用布局内置的 `AppVerticalSplitRatioHandle`，业务页面不得再造拖动条、状态动画或边界回弹。
- **侧边栏上下文型主从：**直接使用 `AppSidebarMasterDetailLayout`。左侧是持续存在的列表/目录/工作区上下文，右侧是主要详情或工作区；紧凑布局下的呈现方式由 package 组件负责。不要在业务页面重写组件内部宽度、展开动效或视差参数，也不要在技能文本列出其构造参数。
- **标题与安全区：**页面标题、返回按钮和 actions 使用 `AppPageHeader` 或 `AppMasterDetailPaneHeader`。组件负责顶部安全区与自动返回按钮，业务页不得复制 leading/back/SafeArea 逻辑。
- **同页内容切换：**使用 `AppContentPageSwitcher`，不要为设置分区、顶层导航 destination、主从详情替换等稳定 shell 内的内容切换再造另一套 AnimatedSwitcher 参数。

## 操作与菜单
- **页面主操作：**添加、上传等单一页面主操作优先 Material `FloatingActionButton(.extended)`；其余页面级操作放标题 actions，内容局部操作留在所属内容旁。
- **图标优先：**返回、搜索、添加、编辑、删除、刷新、分享、下载/上传、复制/移动、播放控制、排序/筛选、更多操作等常见动作优先 Material `Icons.*` + `IconButton` 或带图标菜单项。icon-only 操作必须提供本地化 tooltip/Semantics；陌生、业务专有、高风险或仅凭图标有歧义的操作保留文字。
- **菜单：**直接使用 `AppAdaptiveActionMenu`、`AppActionMenuItem`、`AppActionSubmenu`、`AppActionMenuDivider`。菜单呈现、测量、层级、屏幕适配、关闭动画和 reduced-motion 由 package 负责；技能文本不列出构造参数或内部实现参数。
- **菜单类型：**同一类型/方式/来源的选择，桌面优先菜单，移动优先 Material 选择弹窗；桌面内容菜单支持右键、Menu/Shift+F10，移动端对应长按，并调用同一业务 action。
- **弹窗：**FlutterDesign 自有模态流程直接使用 `showAppMaterialDialog` / `AppMaterialDialogRoute` / `AppMaterialNameDialog`。技能文本不列出其调用参数，也不复制 package 内部 transition 参数。
- **多选功能栏：**直接使用 `AppPinnedMultiSelectLayout` / `AppAdaptiveMultiSelectActionBar`。多选功能栏的拥挤处理、滚动和布局由 package 组件负责；技能文本不列出其构造参数。
- **分类栏：**一级分类使用 `AppCategoryBar`。第二级使用语义匹配的筛选或页面标签；超过两级时更深层进入 Material 选择弹窗并显示当前路径。`AppCategoryBar.actions` 固定在最右侧，不进入标签滚动区；设置页的保存与恢复默认操作使用该槽位。
- **标准设置页面 2：**使用 `AppSettingsPage` 组织分类设置。保存直接调用宿主回调；恢复默认先展示 `showAppMaterialDialog` 确认，确认后才调用宿主回调；每个设置区域显示高亮总标题，正文不画分割线。

## 自有复合控件
- **自绘信号控件：**标准 Material 控件没有等价几何/语义时使用 `AppCustomPaintedSignalControl`。业务层只提供值和语义；画布、弧线、刻度、旋钮和重绘范围由 package 组件负责。不得用它替代 `Slider`、`ProgressIndicator` 等已有 Material 控件。
- **文件选择器：**直接使用 `AppFilePickerButton` + `AppFileBrowserPlatform`。选择 UI 必须属于应用自身 Flutter 窗口，平台/文件系统 adapter 只负责真实文件能力；不得静默回退系统 picker。位置与类型筛选下拉必须使用 `AppAnchoredDropdown` + `AppDropdownItem`，触发器与菜单卡片同色同描边同微圆角，打开时由触发器卡片原位放大接管且选中项保持原位，不得退回 `DropdownButton`、`PopupMenuButton` 或 `MenuAnchor`。技能文本不列出组件调用参数，也不重写目录列表 UI 或内部交互。
- **更多方式打开：**直接使用 `AppMoreWaysToOpenButton` + `AppOpenWithPlatform`。平台层只枚举真实 handler 并定向启动用户选择的 handler；业务层不得硬编码应用名单、猜可执行文件或直接解析 raw platform map。技能文本不列出组件调用参数，禁止用系统 chooser 冒充应用自绘列表。
- **媒体与编辑：**直接使用 `AppVideoPlayer`、`AppImageViewerEditor`、`AppTextEditor`、`AppMusicPlayer`。Material 控制层与组件交互由 package 负责，解码、媒体 I/O、像素导出、文件写入等宿主能力由 adapter/core 提供。技能文本不列出组件构造参数；展示页必须使用真实交互，不用静态截图伪造功能。
- **无缝卡片：**直接使用 `AppSeamlessCard`。来源几何捕获、连续变形、内容交接、反向关闭和 reduced-motion 由 package 组件负责；技能文本不列出调用参数，也不在页面重新实现插值与时序。
- **灵动岛消息：**直接使用 `AppDynamicIslandMessage` + `AppDynamicIslandMessagePlatform`。组件内部几何、spring、正文交接和动画由 package 负责；技能文本不列出调用参数。应用外显示只通过 `shared/platform` adapter 管理平台授权、窗口层级、命中和生命周期。
- **Toast：**直接使用 `AppToastHost` + `AppToastController`。堆叠、生命周期、手势清除、详情展开、进退场和 reduced-motion 由 package 统一负责；技能文本不列出调用参数。

## 普通 Material 结构
- **卡片：**只用于独立且需要把图文/状态/动作综合突出显示的内容单元。明显包含多项、列表、设置组、导航组或可由分区/间距表达层级的内容不要套卡片背景。
- **筛选标签栏：**用于同一结果集筛选；单选用 `ChoiceChip`，多选用 `FilterChip`。标签按内容自适应，不换行；支持触控、鼠标、触控板和键盘可达性，并让当前选择完整可见。
- **页面标签栏：**用于多个同类型页面；选中标签与下方页面 surface 连续连接，未选标签保持轻量状态层。标签过多时横向滚动；拖动只改顺序，不改变当前页面状态。
- **左右比例拖动：**仅在没有现成 FlutterDesign package 控件覆盖时自行实现；必须满足最小 pane 尺寸、键盘可操作、越界阻尼和可访问比例播报。若后续被 package 组件接管，应删除这里的实现参数并改为直接使用该组件。

## 自适应卡片网格
- **统一网格：**控件目录、页面目录、动画目录和插件目录一律使用 `AppResponsiveGrid` 作为唯一响应式卡片网格；业务页面不得自造 `GridView` 列数计算、断点或 `SliverGridDelegate` 参数。
- **列数与宽度：**不给统一卡片网格传入 `itemSizingBuilder`，由组件按 `minItemWidth` / `maxItemWidth` 与滞回自行决定列数；稳定性由组件负责，业务不得自己再算列数或“多少卡片一行”，需要读取结果时使用组件暴露的布局信息而不是重新解析一遍。
- **逐项尺寸：**不同类型卡片需要不同大小时，用 `itemSizingBuilder` 返回公共 `AppResponsiveGridItemSizing`，提供业务所需尺寸与比例。组件统一负责行内宽度分配、重排、滚动和子状态保留；技能与业务页面不复制其布局算法或动效参数。

## 标准设置开关

标准页面采用 `AppTheme.create` 的统一 `SwitchThemeData.thumbIcon`：开启为 Material 勾，关闭为 Material ×。业务页使用普通 `Switch` / `SwitchListTile` 并保留受控值、回调和 disabled 语义，不复制颜色、尺寸或动效。

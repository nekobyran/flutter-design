# 控件与导航

> 规则类型：**持续适用**。首次结构配置属于 `initialization.md`。

## Package 优先规则
- **权威选型：**生成或选型前先读取 `component_index.json` 和 `package:flutter_design/flutter_design.dart` 导出。凡 FlutterDesign package 已提供的自有组件，必须直接调用公共 API；业务层仅负责模型、受控状态、业务回调与平台宿主能力，禁止复制 `assets/` 源码，禁止在业务层或技能文本中重写组件内部布局、动画、断点、弹簧、尺寸或实现参数。
- **正向演进：**仅当产品语义尚未被现有组件覆盖时才在业务层实现；若需调整视觉、动效或几何，必须修改 package 组件源码与对应测试，不得在页面或技能中私自覆盖参数。
- **替代策略：**被自有组件替代的标准 Material 控件（`AlertDialog`、`DialogRoute`、`BottomNavigationBar`、`SnackBar`、`Slider` 及系统文件选择弹窗）在业务中禁用并指向对应公共组件。未被替代的普通 Material 3 控件（`NavigationBar`、`NavigationRail`、`ListTile`、`Card`、`Chip`、`MenuAnchor`、`TextField` 等）继续作为标准基础。
- **自有数值滑块：**业务统一使用公共 `AppSlider`；长胶囊轨道内部的小圆直接显示当前值，离散范围保留节点。组件内部复用 Flutter 的拖动、键盘、RTL 和可调节语义，并持有局部 Overlay；禁止业务直接使用原 Material `Slider`、复制绘制或关闭无障碍。

## 展示应用规范
- **入口结构：**顶层固定为“控件 / 页面 / 动画 / 插件 / 规则”五个入口。“控件”展示可交互目录卡片；“页面”展示整页骨架与自适应布局；“动画”展示页面转场、同路由切换、弹窗、侧栏动效、无缝卡片、灵动岛与 Toast；“插件 / 解决方案”展示亚克力材质、自绘顶栏、Windows 字体/DPI、Web 启动与移动手势方案；“规则”展示 canonical 中文技能分区。页面、动画、插件卡片统一复用响应式网格与卡片视觉。
- **真实视口：**改变页面骨架的组件必须作为真实独立 route 使用完整 viewport，禁止嵌套固定高度画布、横向滚动画布或缩小版 demo 预览。
- **目录直达卡片：**自有整页组件既作为“页面”分类的独立 route，也可在“控件”目录中提供直接直达卡片，点击直接进入其真实全屏 route（完整 viewport、`AppPageHeader`、真实导航与状态）。
- **标识清晰：**FlutterDesign 自有封装组件在目录卡片和测试页醒目标注“自有”；Material 或平台标准控件不得冒充自有。

## 导航与页面外壳
- **主导航：**主导航语义使用 `AppAdaptiveNavigationBar`。不同设备形态（移动竖屏、移动横屏、桌面侧栏）由 package 统一呈现；业务仅提供导航条目与受控选中状态。桌面侧栏需要调整宽度时启用 `sidebarResizable`，拖动、状态与键盘步进由 package 负责；禁止业务自造分割条、伪边框或私有宽度状态。
- **液态玻璃底栏：**需要液态玻璃视觉时，页面骨架使用 `AppLiquidGlassPage(body:, bottomNavigationBar: AppLiquidGlassBottomBar(...))`。由常驻页面本体充当玻璃折射背景，仅使用 package 公共 API；业务提供底栏项与切换回调；禁止在正文使用玻璃材质，禁止复制形变或动效参数。
- **会话与工程侧栏：**聊天或工程目录侧栏使用 `AppAdaptiveConversationSidebar`。`chat` 与 `project` 两种形态、宽屏并列与窄屏独立详情均由 package 负责；条目用 `leading`/`trailing` 承载真实头像与行元数据，`actions` 经滑动面板与行操作菜单共用同一回执。`showCompactHeader` 默认 true，compact 详情自带 `AppPageHeader`；传 false 时业务须提供自己的标准页头与返回入口，宽屏并列不变。业务仅维护会话/工程数据与激活项。
- **标准主从布局：**并列主从使用 `AppAdaptiveMasterDetailLayout`，独立详情 route 使用 `AppMasterDetailPageRoute`。双栏比例调整使用内置 `AppVerticalSplitRatioHandle`；业务负责主从选择协调；禁止业务自造拖动条、拖拽状态或回弹算法。
- **侧边栏上下文主从：**左侧常驻上下文而右侧为主工作区的主从场景，使用 `AppSidebarMasterDetailLayout`。紧凑折叠与视差由 package 负责；业务仅提供左侧目录与右侧工作区。
- **页面标题栏：**页面标题、返回与操作统一使用 `AppPageHeader` 或主从专用的 `AppMasterDetailPaneHeader`。顶部安全区与返回按钮由组件处理；业务仅提供标题文案与 action 控件；禁止重复套用 `SafeArea` 或伪造 leading。
- **同页内容切换：**稳定 shell 内部多页面或多视图切换使用 `AppContentPageSwitcher`。业务提供当前子页面；禁止在业务层重复封装 `AnimatedSwitcher` 参数。

## 操作、菜单与弹窗
- **主操作与图标：**单一主操作优先 Material `FloatingActionButton(.extended)`；其余页面级操作放标题栏 actions。常见操作优先 `Icons.*` + `IconButton` 并提供本地化 tooltip/Semantics；仅凭图标有歧义的操作保留文字。
- **自适应菜单：**操作菜单统一使用 `AppAdaptiveActionMenu`、`AppActionMenuItem`、`AppActionSubmenu`、`AppActionMenuDivider`。弹出定位、层级、边界适配与动画由 package 负责；技能文本不列出构造参数或内部实现参数；桌面优先右键与菜单键触发，移动端长按触发；业务仅提供菜单项定义与执行 action。
- **自绘 Material 弹窗：**模态流程使用 `showAppMaterialDialog`、`AppMaterialDialogRoute` 或 `AppMaterialNameDialog`，替代标准 `AlertDialog`。桌面端贴顶居中展开并带模糊遮罩，消费顶部安全区；移动端使用精准缩放淡入；业务仅提供弹窗标题、正文与操作按钮；禁止在外层嵌套标准 `Dialog` 或二次 padding 外壳。
- **多选功能栏：**列表多选操作使用 `AppPinnedMultiSelectLayout` 与 `AppAdaptiveMultiSelectActionBar`。悬浮吸顶、空间拥挤滚动与动画由 package 负责；业务仅提供选中集合与批量操作 actions。
- **分类标签栏：**一级分类导航使用 `AppCategoryBar`。业务维护受控选中 index、分类列表及 actions 回调；分类点击、滚轮拖动与指示器由 package 负责；禁止业务复制指示器计算、曲线或弹簧参数。
- **标准设置页：**分类设置统一使用 `AppSettingsPage`。保存直接触发回调，恢复默认前调用 `showAppMaterialDialog` 确认；业务提供设置分组与表单条目；组件保持标题高亮与无分割线设计。

## 自有复合控件
- **自绘信号控件：**标准 Material 无等价几何时使用 `AppCustomPaintedSignalControl`。业务仅传入数值与语义标记；绘制、刻度与弧线由 package 负责；禁止用其替代 AppSlider 或 ProgressIndicator。
- **自绘文件选择器：**应用内文件选择使用 `AppFilePickerButton` + `AppFileBrowserPlatform`，替代系统文件弹窗。选择 UI 由应用 Flutter 窗口自绘，下拉筛选统一使用 `AppAnchoredDropdown` + `AppDropdownItem`；平台 adapter 仅提供实际目录枚举与文件 I/O；不得静默回退系统 picker。
- **应用打开方式：**文件打开方式使用 `AppMoreWaysToOpenButton` + `AppOpenWithPlatform`。应用自绘候选列表；平台 adapter 负责枚举系统关联 handler 并执行调用；禁止业务层硬编码应用路径；禁止用系统 chooser 冒充应用自绘列表。
- **媒体与编辑器：**视频播放使用 `AppVideoPlayer`，图片查看与编辑使用 `AppImageViewerEditor`，富文本编辑使用 `AppTextEditor`，音频播放使用 `AppMusicPlayer`。控制层与交互由 package 负责，业务与底层 adapter 负责解码与文件读写；展示页必须使用真实交互。
- **无缝卡片展开：**列表卡片到详情容器的连续几何形变使用 `AppSeamlessCard`。形变、层级交接与反向关闭由 package 负责；业务仅提供折叠态与展开态内容；禁止业务手写 Hero 或插值算法。
- **灵动岛胶囊消息：**状态胶囊通知使用 `AppDynamicIslandMessage` + `AppDynamicIslandMessagePlatform`。内部几何、交接与动画由 package 负责；应用外浮窗由平台 adapter 管理层级与生命周期；业务仅提供通知数据与操作。
- **Toast 提示系统：**轻量反馈使用 `AppToastHost` + `AppToastController`，完全替代 `SnackBar`。支持底部、右上、顶部位置与滑动手势关闭；堆叠、生命周期与动效由 package 统一管理；业务仅调用 controller 发送消息。

## 普通 Material 结构与自适应网格
- **卡片使用边界：**普通 `Card` 仅用于独立图文/状态单元；多行列表、设置组或导航组优先用间距与分区表达层级，不得无端套用卡片背景。
- **筛选与标签：**单选筛选用 `ChoiceChip`，多选筛选用 `FilterChip`；保持自适应不换行与键盘可达。
- **自适应卡片网格：**控件、页面、动画与插件目录一律使用 `AppResponsiveGrid` 作为唯一响应式卡片网格。不传 `itemSizingBuilder` 时组件自动按滞回计算列数；需要特定尺寸时传入 `AppResponsiveGridItemSizing`；业务不得手写 `GridView` 列数或断点算法。
- **标准设置开关：**开关采用 `AppTheme.create` 统一的 `SwitchThemeData.thumbIcon`（开启对勾，关闭叉号）；业务使用标准 `Switch` / `SwitchListTile` 并保持受控状态。

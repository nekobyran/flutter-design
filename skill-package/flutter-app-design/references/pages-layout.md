
- **自动返回按钮：** 标准页面头默认启用 `automaticallyImplyLeading`；当当前 Navigator 可返回时自动显示返回按钮。主页和一级页无需手写空 leading，非主页/非一级页也禁止各自复制返回按钮逻辑。
- **顶栏安全区程序化：** 所有标准页面、主从 pane、聊天详情页必须使用 `AppPageHeader` / `AppMasterDetailPaneHeader`；这些组件内部消费 `SafeArea(top: true)`，保证顶栏上边距内只出现背景，不出现按钮或文字。
# Pages and Layout

> Rule class: **ongoing**.

## 标准页面设计
- **设置页面：**根标题表达“设置”，子页只显示当前分区。主/从标题 `onSurface`，分组/内部子标题 `primary`，普通图文与说明 `onSurfaceVariant`，主文 `onSurface`，右侧值 `primary`。标题区水平 32dp、上 28dp、下 20–24dp；子标题距上组 32dp、距首项 12dp；设置项水平 32–40dp、行距 8dp。枚举/多选关闭时只显示文本，多个值用简短分隔或“已选 N 项”，不显示 chip、勾选或输入框外观。
- **新页面样本：**从 `assets/samples/standard_adaptive_page.dart` 生成结构，再接入真实数据；样本文案不得进入业务代码。

## 主从结构页面设计规范
- 主从页面正式分为两种：**标准路由型主从**与**侧边栏上下文型主从**。两者都属于页面骨架，不再把侧边栏上下文型当普通导航侧栏预览。
- **标准路由型主从：**竖屏/紧凑宽度下主页面可独立进入从页面，横屏/宽屏才将同一主/从页面并列。适用于“列表 → 子列表”“列表 → 项目详情”等从页面具有真实路由/Back 语义的结构。竖屏主/从为独立路由，不保留从栏卡片外观。
- 标准路由型分别保存 `previewDetailId` 与 `explicitDetailId/hasExplicitDetailSelection`。横屏默认高亮首项只算预览；点击、键盘激活、恢复详情或 deep link 才算真实选择。`AppAdaptiveMasterDetailLayout` 只负责并列几何，页面自身必须实现这套选择状态与 breakpoint 路由协调器，禁止仅用 `width >= breakpoint ? wide : compact` 重建两个布局冒充完成主从转换。
- 标准路由型横转竖：未真实选择回主页面；已选择则先记录当前 `detailPaneRect`，将主从作为旧页面，从页面由 `detailPaneRect.left` 的像素位置向左覆盖到全屏，路由只创建一次，并复用同一详情状态/ScrollController 以保留表单、滚动、焦点和未保存输入。竖转横时先让底层主从恢复并取得新的 detail pane 位置，再把当前详情路由严格反向收拢到新 `detailPaneRect.left` 后收敛路由层级；转换期间加锁防止重复 push/pop 和 breakpoint 抖动。
- **侧边栏上下文型主从：**左侧是持续存在的列表/目录/分类/工作区上下文，右侧是主要详细内容或工作区；左侧不是独立业务详情路由。典型使用条件就是“左侧列表 + 右侧丰富详细内容”。紧凑宽度下把左侧上下文收进应用自己的 drawer/sheet/pane 入口，右侧详情仍是当前页面，禁止为了复刻宽屏外观把左侧上下文 push 成一个假详情路由。
- 选择规则：如果紧凑模式存在真正的“主页面 → 从页面”导航关系，包括列表→子列表或列表→项目详情，使用标准路由型；如果左侧仅负责持续切换右侧主要详情/工作区，使用侧边栏上下文型。
- **顶部背景契约：**两种主从在宽屏时都必须让左右 pane 的背景/surface 从物理窗口顶部一直延伸到底部，包括状态栏背后；每个 pane 的标题/header 位于该 pane 内部，并只给可读/可交互内容消费状态栏/安全区 inset。禁止先放一个跨全宽标题/AppBar，再从标题下方才开始左右 pane 背景，也禁止嵌套 Scaffold 重复消费顶部 inset。
- **标题与分隔契约：**标准路由型、侧边栏上下文型和标准设置页的 pane header 使用同一标题几何：相同顶部安全区、leading 48dp 槽、标题起始位置和标题字号/权重；无返回/菜单动作的一侧仍保留等宽 leading 槽，避免左右标题错位。pane header 与列表/详情正文之间、左右 pane 之间都不画额外 `Divider` / `VerticalDivider` / 1px 边框；层级只由 surface、选中状态和留白表达。
- `AppAdaptiveMasterDetailLayout` 的持续宽度契约：调用方在 `<840dp` 使用单栏；`840–1199dp` 双栏时 master pane 默认 `360dp`；`>=1200dp` 时默认 `412dp`。标准路由型主从默认使用贴边双 pane：`outerPadding=0`、`gap=0`、`detailRadius=0`，左侧使用 `surfaceContainerLow`、右侧使用 `surface`，左右之间不得插入 Divider/边框。只有真实产品需要内嵌装饰容器时才显式覆盖这些呈现参数；仅真实产品布局需求允许显式覆盖 `masterWidth`，禁止从截图分辨率按比例放大这些逻辑宽度。

# 页面与布局

> 规则类型：**持续适用**。

## 标准页面设计
- **自动返回按钮：**标准页面头默认启用 `automaticallyImplyLeading`；当前 Navigator 可返回时自动显示返回按钮。主页和一级页无需手写空 leading，非主页/非一级页也禁止各自复制返回按钮逻辑。
- **顶部安全区程序化：**所有标准页面、主从 pane、聊天详情页使用 `AppPageHeader` / `AppMasterDetailPaneHeader`；组件内部负责顶部安全区，顶栏区域只绘制背景，不让业务按钮或文字侵入。
- **设置页面：**根标题表达“设置”，子页只显示当前分区。主/从标题用 `onSurface`，分组/内部子标题用 `primary`，辅助说明用 `onSurfaceVariant`，主文用 `onSurface`，右侧值用 `primary`。枚举/多选关闭时只显示文本，不把 chip、勾选或输入框外观长期留在静态设置行。
- **标准设置页面 2：**直接使用 `AppSettingsPage`、`AppSettingsCategory`、`AppSettingsSection`。一级分类由 `AppCategoryBar` 切换；分类栏右侧固定保存与恢复默认操作。子分区正文不画 `Divider`/`VerticalDivider`/1px 边框，只在每个区域顶部显示 `primary` 色的高亮总标题，以留白和 surface 表达层级。恢复默认必须先通过 `showAppMaterialDialog` 确认，取消时不得触发回调。
- **新页面样本：**初始化或需要样板时从 `assets/samples/standard_adaptive_page.dart` 生成结构，再接入真实数据；样本文案不得进入业务代码。常规产品页面优先直接使用 `package:flutter_design/flutter_design.dart` 的公共组件，不复制样板中的组件实现。

## 主从结构
- 主从页面分为两种：**标准路由型主从**与**侧边栏上下文型主从**。两者都是页面骨架，不把侧边栏上下文型当普通导航侧栏预览。
- **标准路由型主从：**紧凑模式存在真实“主页面 → 从页面”导航关系，例如列表→子列表、列表→项目详情；宽屏时把同一主/从页面并列。使用 `AppAdaptiveMasterDetailLayout` 负责 package 内部并列几何，业务层只维护真实选择语义、路由状态和详情数据。
- 横屏默认高亮首项只能视为预览；点击、键盘激活、恢复详情或 deep link 才算真实选择。需要同时保留“预览选择”和“显式选择”语义，避免旋转后把预览误当真实详情。
- 紧凑/宽屏转换必须复用同一详情状态、滚动、焦点和未保存输入；不得因为断点变化挂载两套独立业务树，也不得让 breakpoint 抖动重复 push/pop。若需要几何连续的主从路由转换，使用 package 已提供的页面过渡能力，不在页面重新写位移、时长或曲线参数。
- **侧边栏上下文型主从：**左侧是持续存在的列表/目录/分类/工作区上下文，右侧是主要详细内容或工作区；左侧不是独立业务详情路由。使用 `AppSidebarMasterDetailLayout`，紧凑宽度下通过应用自身 sidebar/drawer/pane 入口呼出左侧上下文，右侧详情仍是当前页面。
- **选择规则：**紧凑模式存在真实 Back/Pop 关系时用标准路由型；左侧仅负责持续切换右侧主要详情/工作区时用侧边栏上下文型。
- **顶部背景：**宽屏左右 pane 的背景/surface 从物理窗口顶部延伸到底部，包括状态栏或桌面顶栏背后；每个 pane 的标题/header 位于自身 pane 内，只让可读/可交互内容消费安全区。禁止先放跨全宽标题再从标题下方开始 pane 背景，也禁止嵌套 Scaffold 重复消费顶部 inset。
- **标题与分隔：**标准路由型、侧边栏上下文型和设置页使用同一 package 页面头体系；左右 pane 之间、pane header 与正文之间不额外画 `Divider` / `VerticalDivider` / 1px 边框，层级由 surface、选中状态和留白表达。
- `AppAdaptiveMasterDetailLayout` 的断点、默认 pane 宽度、gap、圆角和 surface 默认值由 package 组件自身维护。业务层只在真实产品布局需求下通过公开 API 做必要覆盖，禁止从截图尺寸推导或在技能文本复制组件内部默认参数。

- Resizable layouts support actual pane ratios 1:6 through 6:1. Use `AppMasterDetailContentViewport` for narrow-pane content; never replace this range with fixed pixel clamps in settings.

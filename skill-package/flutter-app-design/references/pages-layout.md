# Pages and Layout

> Rule class: **ongoing**.

## 标准页面设计
- **设置页面：**根标题表达“设置”，子页只显示当前分区。主/从标题 `onSurface`，分组/内部子标题 `primary`，普通图文与说明 `onSurfaceVariant`，主文 `onSurface`，右侧值 `primary`。标题区水平 32dp、上 28dp、下 20–24dp；子标题距上组 32dp、距首项 12dp；设置项水平 32–40dp、行距 8dp。枚举/多选关闭时只显示文本，多个值用简短分隔或“已选 N 项”，不显示 chip、勾选或输入框外观。
- **新页面样本：**从 `assets/samples/standard_adaptive_page.dart` 生成结构，再接入真实数据；样本文案不得进入业务代码。

## 主从结构页面设计规范
- 只有“竖屏可从主页面独立进入从页面，横屏才并列同一主/从页面”属于主从；导航侧栏+页面、目录栏+单工作区、筛选栏+结果区均不属于主从。
- 竖屏主/从为独立路由且背景同色，不保留从栏卡片外观。
- 分别保存 `previewDetailId` 与 `explicitDetailId/hasExplicitDetailSelection`。横屏默认高亮首项只算预览；点击、键盘激活、恢复详情或 deep link 才算真实选择。`AppAdaptiveMasterDetailLayout` 只负责并列几何，页面自身必须实现这套选择状态与 breakpoint 路由协调器，禁止仅用 `width >= breakpoint ? wide : compact` 重建两个布局冒充完成主从转换。
- 横转竖：未真实选择回主页面；已选择则先记录当前 `detailPaneRect`，将主从作为旧页面，从页面由 `detailPaneRect.left` 的像素位置向左覆盖到全屏，路由只创建一次，并复用同一详情状态/ScrollController 以保留表单、滚动、焦点和未保存输入。竖转横时先让底层主从恢复并取得新的 detail pane 位置，再把当前详情路由严格反向收拢到新 `detailPaneRect.left` 后收敛路由层级；转换期间加锁防止重复 push/pop 和 breakpoint 抖动。
- `AppAdaptiveMasterDetailLayout` 的持续宽度契约：调用方在 `<840dp` 使用单栏；`840–1199dp` 双栏时 master pane 默认 `360dp`；`>=1200dp` 时默认 `412dp`。仅真实产品布局需求允许显式覆盖 `masterWidth`，禁止从截图分辨率按比例放大这些逻辑宽度。

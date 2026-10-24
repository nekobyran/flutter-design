# 动效配方

> 规则类型：**持续适用**。实现或审查具体组件动效时加载本分区；通用动效决策/曲线由 `motion-core.md` 负责，直接操控物理由 `motion-gesture.md` 负责。

## 通用配方
- **按钮/按压：**按下立即给出轻量反馈；图标与文字作为一个整体变化，不加入装饰性弹跳。
- **普通 Material 菜单/Popover/Select：**从触发点建立空间来源，打开与关闭都保留可见过渡；快速重复开关要从当前可见状态继续，而不是每次从零重播。
- **Tooltip：**使用短、轻的淡入/缩放；相邻 Tooltip 连续浏览时应缩短重复等待，避免鼠标移动时不断制造延迟。
- **普通 Dialog/Modal：**使用中心来源的短淡入/轻缩放并同步 backdrop；Esc/back 通过共享路由/escape 路径退出。只有明确产品理由才使用明显更长的模态动画。
- **Drawer/Sheet：**沿自身几何方向进入/退出；用户开始直接拖动后切换到手势驱动与物理 settle，不让固定 Tween 与手势竞争。
- **Accordion/Collapse：**只动画必要的内容范围/clip/opacity，不让大子树长时间处于布局动画。
- **Stagger：**仅用于少量、低频的首次强调项，不阻塞交互，不在高频滚动列表中重复播放。
- **Hold-to-confirm：**进度必须代表真实安全/提交语义；取消或松开时快速恢复，不把它当装饰动效。
- **Tab/Segment 指示器：**从当前实际 rect 连续移动，不闪回初始位置，也不同时插值大量无关文本/背景属性。
- **Scroll reveal：**只用于展示/营销/规范页或真正低频的强调内容；功能列表不为装饰逐项 reveal。
- **Crossfade：**先解决时序和 opacity 双影问题；只有短交接确实需要且性能允许时才用轻 blur。

## FlutterDesign package 组件
下列组件已经由 package 维护完整动效实现。业务页面只调用公共 API，不在技能文本、页面或 demo 中复制其内部时长、曲线、spring、scale、几何或关键帧；需要改变动效时直接修改 package 组件与相应测试。

- **菜单：**`AppAdaptiveActionMenu` 及其 item/submenu/divider。
- **Material 弹窗：**`AppMaterialDialogRoute` / `showAppMaterialDialog`。桌面端由 route 内同一实现呈现贴顶下移、渐深高斯模糊遮罩、无阴影、底部圆角与左对齐标题；移动端保持精确 Material Files 过渡。
- **无缝卡片：**直接使用 `AppSeamlessCard`；技能文本不列出调用参数。
- **锚定下拉卡片框：**直接使用 `AppAnchoredDropdown`；`AppCardMorphRevealTransition` 负责触发器矩形到菜单矩形的原位变形与重绘裁剪，`AppStaggeredFadeReveal` 负责选中项以外逐个渐隐出现。业务页面不重新实现插值、圆角或时序。
- **灵动岛消息：**直接使用 `AppDynamicIslandMessage`；平台浮窗能力通过 `AppDynamicIslandMessagePlatform` 接入，技能文本不列出调用参数。
- **Toast：**直接使用 `AppToastHost` / `AppToastController`，并以它替代 `SnackBar`；提供底部、右上与上方三种位置，三者采用 SnackBar 的 `inverseSurface` / `onInverseSurface` / `inversePrimary` 配色并全部支持右滑移出，底部新项以 0.70 -> 1 放大进入且进度条为 2dp，技能文本不列出其余调用参数。
- **内容切换与页面过渡：**`AppContentPageSwitcher`、`AppIndependentPageTransitionsBuilder`、`AppIndependentPageRoute` 等共享实现直接复用，不在调用点重新声明一套动画参数。

## 配方验证
- 快速重复 open/close/toggle，确认组件能从当前状态重定向且退出帧存在，而不是只检查最终状态。
- reduced-motion 必须通过 `motion-core.md` 的统一策略；package 组件的最终几何与状态仍由组件自身定义。
- 修改 package 组件动效时，测试至少覆盖进入、退出/反向、快速重入和 reduced-motion；技能正文不作为组件内部参数的第二事实源。

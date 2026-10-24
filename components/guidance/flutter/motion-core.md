# 动效核心

> 规则类型：**持续适用**。需要决定是否使用动效、实现策略、曲线/时长、性能或 reduced-motion 行为时加载本分区。初始化只负责建立基础转场接线。

## 决策模型
- 先决定**是否需要动画**，再决定如何动画：频率 → 目的 → 实现方式 → 动画属性 → 曲线/时长或 spring → 中断/退出 → reduced-motion/输入方式 → 真实观感检查。高频键盘操作和每天大量重复的交互默认直接切换；频繁 hover/导航/toggle 只保留近乎不可察觉的反馈；普通 Dialog/Drawer/Toast/详情切换可以使用标准动效；明显的“愉悦感”只用于低频成功、首次使用等场景。
- 每个动画都必须有明确目的：反馈、空间连续性、状态提示、避免突兀变化、低频解释或少量关键时刻。仅“更酷”不是理由。阅读、比较和生产力界面保持稳定，不让重要数据为了装饰持续移动。
- 优先复用项目已有 motion token 或已验证转场。新增时长、曲线或 spring 必须扩展共享系统，不创建近似重复的一套。仅从代码无法确认观感时，应做慢放/逐帧或真实设备检查，而不是凭感觉发明参数。
- 有录屏可校准时，使用稳定的文字、图标或边缘锚点跨帧比较位置、缩放和透明度；几何证据优先于单帧主观印象。

## Flutter 实现与性能
- 使用满足行为需求的最低成本实现：简单状态优先 implicit animation/controller 和 `FadeTransition`/`ScaleTransition`/`SlideTransition`；只有可中断、手势驱动或携带速度的运动才使用可重定向 controller 或 spring simulation。基础 fade/scale 不新增动效依赖。
- 高频路径优先 transform/opacity/clip。避免持续动画 `width/height/padding/margin/top/left` 引发反复 layout；语义明确的 collapse/accordion 可以是短、小范围例外。`AnimatedContainer` 不做“transition all”，明确列出需要变化的属性。
- 进入/退出不要从 `scale 0` 开始。小 surface 可用轻缩放 + opacity；触发型 surface 的 origin 来自触发点/anchor；居中模态可从中心 origin。
- 位移应相对组件、viewport 或真实 pane rect，而不是截图像素。主从和 route morph 以实际 pane/constraint 几何为准。手势更新保持局部；只有 profiling 证明需要时才加 `RepaintBoundary`。动画帧内禁止可避免的 IO、大布局工作或整树 `setState`。

## 曲线与时长
- 进入/退出通常使用响应快、收尾缓的 ease-out；已经可见对象的 A→B 移动/morph 通常使用 ease-in-out；hover/color 使用短 ease/ease-out；真实匀速进度、marquee 或 hold progress 才用 linear。普通交互 UI 不以 ease-in 作为主要响应曲线。
- 通用动效可以使用共享曲线 token；如果项目已有更精确 token，以项目 token 为准。
- 按压、Tooltip、小 Popover、菜单、普通模态、本地页面、Drawer/Sheet 等应保持各自适合的短时长预算。普通生产力 UI 出现明显长动画必须有明确原因。具体 FlutterDesign package 组件的时长由组件源码维护，不在技能正文复制。
- 专业/生产力 UI 保持利落、短、低弹跳。没有语义理由时，同一产品内的组件不能突然使用另一套动效性格。

## 可访问性与输入
- 每个动画都要支持 reduced motion：去掉大位移、spring、视差、overshoot 和长距离 scale/scroll；必要时保留短 opacity/color/focus/state 反馈。大页面转场可退化为短 crossfade 或直接到最终状态。
- hover 动效只在真实 hover-capable 精确指针存在时运行，不能仅因为 viewport 很宽就启用；触摸输入不得制造伪 hover。
- 功能型 UI 避免持续全屏运动、缓慢无限振荡或频繁大亮度变化。声音、触觉、视觉若同时使用，应对应同一个成功/错误/提交/snap 因果事件；缺少任一反馈通道时 UI 语义仍必须成立。

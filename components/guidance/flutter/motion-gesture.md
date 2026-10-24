# 手势动效与物理

> 规则类型：**持续适用**。拖拽、滑动、Sheet、直接操控、中断、速度、spring、动量、橡皮筋或手势验证发生变化时加载本分区；只有同时修改通用时长/曲线策略时才需要配合 `motion-core.md`。

## 直接操控
- 用户直接操控的对象（Drag、Swipe、Sheet、可拖浮层）在越过很小的方向判定后跟随指针/手指，保留初始抓取偏移；即使指针离开可视边界，也应依靠 gesture arena / pointer ownership 继续追踪。pointer-down 立即反馈，release 决定提交。
- 同一直接操控只由一个主 pointer 驱动，第二个触点不得抢占对象造成跳变。
- 手势驱动动画必须可中断。新输入从当前可见值接管；反向时保持位置和速度连续。高频 toggle/toast/list 状态也应从当前值重定向，而不是每次从零重播 Tween/keyframe。
- 冲突手势尽可能并行识别，意图明确后再取消失败 recognizer；不要为了“更安全”人为插入等待。

## Spring、速度与边界
- 普通 UI spring 默认接近临界阻尼或无明显 overshoot；明显 bounce 只用于真实携带动量的 flick/throw/drag release。维护共享 spring token，不为单个页面临时发明一套参数。
- Spring 的可信语义是响应/settle，而不是固定 Tween 时长。中断、反向和 release 时把当前速度传给下一段 simulation，不丢失动量。
- Snap/dismiss 同时参考位置和 release velocity。阈值按组件尺寸、逻辑像素、设备刷新率和真实交互校准，不从截图复制常量。
- 越界拖动使用渐进阻力而非硬墙；越界越大，新增视觉位移越小，release 后回到合法边界。
- 空间连续性必须可逆：对象朝来源/目标关系退出。右侧 panel 向右退出；触发点 Popover 回到 trigger。正反向 easing 可以不同，但空间方向不能违背来源几何。

## Drag-to-dismiss 与 Sheet
- drag-to-dismiss 直接跟随 pointer，保留速度、允许受阻越界，并用“位置 + 速度”决定 dismiss/snap；settle 从当前速度开始。settling 期间仍应支持反向和重新抓取。
- Drawer/Sheet 使用自身实际宽高决定离屏几何。用户接管后从预设转场切换到直接 drag + spring settle，不让固定时长 Tween 与手势竞争。
- 已由 FlutterDesign package 封装的手势组件直接使用 package 行为；技能不复制其内部 spring、阻尼、阈值或位移参数。

## 验证
- 新 drag/swipe/sheet/spring 行为在真实触摸硬件上验证抓取偏移、反向、速度连续、边界阻力、重新抓取和 settle；模拟器结果仅作补充。
- 高刷新手势至少检查 60Hz 与一个可用的 90/120Hz 级模式。Debug 卡顿不能作为 Release 结论；性能问题使用 profile/release 帧数据判断。

## Split-ratio return and bounds

- Both resizable master-detail layouts default to actual pane ratios 1:6 through 6:1 (1/7..6/7). The standard layout subtracts the handle hit width before calculating ratios; the overlay sidebar handle does not consume pane width. Fixed initial widths do not restrict user resizing. Explicit product pixel bounds remain opt-in.
- Release and route cover/return clear active feedback to 4dp. A stationary pointer's synthetic re-entry and restored focus must not expand the handle. Real pointer movement resumes hover; only handled Left/Right/Home/End keys activate keyboard feedback.
- `AppMasterDetailContentViewport` provides horizontal scrolling for content whose minimum readable width exceeds a narrow pane, without restricting the split range or replacing child state. Settings use 200dp master content and 320dp detail content.
- Open-source reference: `toshiaki-h/split_view` uses grip-excluded available extent and normalized pane weights. Reuse that calculation with the package's existing direct manipulation and spring contract.

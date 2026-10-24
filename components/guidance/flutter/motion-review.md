# 动效审查与验证

外部方法论参考：`external/emilkowalski-animation-reference/SKILL.md`。该资料固定版本、记录来源、仅作建议，不能覆盖 FlutterDesign 自身的动效 token、平台或可访问性契约。

> 规则类型：**持续适用**。进行动画审查、机会发现、术语统一或验证方法设计时加载本分区；只有真正要修改实现时才同时加载对应实现分区。

## 审查清单
- 审查必须严格覆盖：目的/频率、曲线/时长、origin/空间路径、可中断性、性能、reduced-motion/输入门控、共享 token 一致性、产品动效性格，以及“这个交互是否根本不该有动画”。仅“能跑”不能作为验收证据。
- 高优先级缺陷包括：高频/键盘操作仍有明显运动；普通 UI 使用 ease-in 作为主要响应；无理由的长动画；从 scale 0 进入；触发型 surface 从错误 origin 生长；频繁状态使用不可重定向 keyframe；每帧大范围 layout；整树 rebuild；缺 reduced motion；触摸伪 hover；进入/退出方向相互矛盾；列表每项都做重动画；项目里出现多套近似 curve/duration。
- 修复顺序：删除不该存在的动效 → 减少距离/属性 → 修正曲线/时序 → 修正 origin/路径 → 支持从当前状态重定向 → 减少 rebuild/repaint → 补 reduced-motion/输入门控 → 最后做细节润色。
- 新增动效机会应很少：优先补缺失的 press 反馈、突兀的有意义状态变化、不清楚的空间来源，或少数首次使用/成功时刻。不要为了让页面“活起来”而动画所有组件。
- 修改现有系统前先建立 motion map：共享 curve/duration/spring token、controller/Tween/implicit animation、route transition、gesture simulation、reduced-motion 分支和高频入口。扩展已有体系，不另建平行体系。
- 动效变更计划要指出具体文件/组件、当前缺陷、复用的 token/公共组件、实现边界、机械测试和观感检查。源码结构发生漂移时先检查，不猜。
- FlutterDesign package 已封装组件的具体内部时长、曲线、spring、几何或关键帧以组件源码和测试为唯一事实源；审查技能只判断行为是否符合语义，不复制一份参数表。

## 术语
- 统一使用：Fade、Slide、Scale、Pop、Reveal、Enter/Exit；Keyframes、Tween/Interpolation、Stagger、Orchestration、Delay；Crossfade、Morph、Shared-element transition、Layout animation、Origin-aware animation；Scroll reveal、Scroll-driven、Parallax、Page/View/shared transition；Hover、Press/Tap、Hold-to-confirm、Drag/Reorder、Swipe-to-dismiss、Rubber-banding、Ripple。
- curve 语义：ease-out = 快响应、慢收尾；ease-in-out = 两端慢、中间快，适合可见 A→B；ease = 轻量状态变化；linear = 真正恒定进度。普通交互 UI 不把 ease-in 当主要响应。
- physics 术语：Spring、Damping、Bounce/Overshoot、Momentum、Velocity、Perceptual duration、Interruptible animation。Marquee/Loop/Yoyo/Orbit/Pulse/Float/Idle 等持续吸引注意的效果在生产力 UI 默认关闭，并始终遵循 reduced motion。
- 视觉交接术语：Blur、Clip、Mask、before/after slider、line drawing、text morph、Skeleton/Shimmer、Number ticker。数字宽度变化可能导致抖动时使用 tabular/monospaced digits。

## 验证
- 新 route、spring、drag 或复杂 crossfade 做慢放/测试时间线检查，观察起止是否突兀、origin、opacity/transform 同步、空白间隙和双重曝光。
- 关键动画至少断言中间帧，不只断言最终状态；检查 opacity/offset/scale/rect 的关系。pop/reverse 单独测试，不默认 `reverse()` 就正确。
- 手势行为在真实触摸硬件验证；高刷新在可用时覆盖 60Hz 和至少一个 90/120Hz 级模式。
- 性能在 profile/release 判断，并使用 Flutter performance overlay/DevTools frame chart 检查 UI/Raster spike。Release 看起来流畅也不能掩盖结构上昂贵的每帧 layout/rebuild。
- 发布前用正常速度重新检查 reduced motion、鼠标、触摸、反向/返回导航。开发阶段反复观看会适应时序错误，因此最终验收要包含一次“新鲜”的正常速度检查。

# Architecture and Theme

> Rule class: **ongoing**. First-run structural wiring is owned by `initialization.md`.

## Shared architecture
- 横/竖屏、桌面/移动必须分别设计，但复用同一 Flutter Widget Tree、状态、目的地模型和回调，只切换呈现。
- 尽可能使用 Material 3、`ColorScheme` 和语义状态层，不自绘已有等价控件。已有封装直接使用控件名，业务页面只传模型、状态与回调，不在本技能重复控件内部数据。
- `Esc`/返回必须由共享 `AppEscapeDispatcher` 分层处理，一次只消费一层：关闭顶层菜单/浮层 → `Navigator` 顶层 Dialog/独立路由 → 根路由上的输入法/文本编辑等当前控件本地取消 → 当前业务页的分类/导航回退 → 根路由停止。这样弹窗内输入框有焦点时 Esc 仍先关闭弹窗，而根页面编辑态不会误触发导航。`Esc` 绝不退出软件；退出仅由关闭按钮、系统关闭命令或明确退出动作触发。
- Dart 只负责 UI、主题、导航、动效、输入接线和瞬时状态；协议、下载、解析、校验、转换、存储与算法放 Rust shared core。单文件不超过 3000 行；页面放 `lib/pages/<page>/`，共享能力按 `lib/shared/<capability>/` 分子模块。

## 颜色规则
- 亮/暗色、Android 动态色和 Windows 材质共用 `ColorScheme` 的 surface/container/on-* 层级；禁止页面硬编码品牌色或截图色。
- selected/hover/focus/pressed/disabled/error 从主题派生且不改变几何；正文对比度至少 4.5:1，颜色不得是唯一状态提示。
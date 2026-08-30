# Architecture and Theme

> Rule class: **ongoing**. First-run structural wiring is owned by `initialization.md`.

## Shared architecture
- 横/竖屏、桌面/移动必须分别设计，但复用同一 Flutter Widget Tree、状态、目的地模型和回调，只切换呈现。
- 尽可能使用 Material 3、`ColorScheme` 和语义状态层，不自绘已有等价控件。已有封装直接使用控件名，业务页面只传模型、状态与回调，不在本技能重复控件内部数据。
- `Esc`/返回必须由共享 `AppEscapeDispatcher` 分层处理，一次只消费一层：关闭顶层菜单/浮层 → `Navigator` 顶层 Dialog/独立路由 → 根路由上的输入法/文本编辑等当前控件本地取消 → 当前业务页的分类/导航回退 → 根路由停止。这样弹窗内输入框有焦点时 Esc 仍先关闭弹窗，而根页面编辑态不会误触发导航。`Esc` 绝不退出软件；退出仅由关闭按钮、系统关闭命令或明确退出动作触发。
- 单文件不超过 3000 行；页面放 `lib/pages/<page>/`，共享 UI 按 `lib/shared/<capability>/` 分子模块，平台/FFI/MethodChannel 适配器集中到 `lib/shared/platform/`（已有工程允许等价的 `lib/src/shared/platform/`）。

## 薄 Dart 展示层与可信边界
- Dart 展示层只拥有 Widget 组合、主题、布局、导航、动效、可访问性、本地化、输入接线，以及只影响当前视图的瞬时状态，例如焦点、展开/选中、文本编辑器、滚动位置、busy/progress 展示和 UI-only 格式化。它不得成为业务事实源。
- 协议/网络请求构造、响应解析、JSON/bytes 解码、下载、鉴权/权限决策、业务校验、领域状态机、重试/退避/幂等、缓存一致性、持久化、文件遍历或修改、进程/shell、密码学、模型转换和可复用算法优先放 Rust shared core；仅真正依赖 Flutter/native 插件的 OS 能力放窄的 `shared/platform` adapter。
- 普通 page/widget 文件禁止直接调用 `MethodChannel`/`EventChannel`、`dart:ffi`、`dart:io` 或执行副作用的系统插件；这些调用只能存在于职责明确的 platform/shell adapter。Widget 可以依赖 adapter 接口与类型化结果，但不得解析平台 raw map/JSON、拼协议字段或猜测平台 handler/能力。
- Dart → core/native 发送显式、类型化的用户 intent/command；core/native → Dart 返回不可变、展示所需的 snapshot/result。平台 handler id、文件 token、任务 id 等保持不透明，Dart 不从字符串结构推导权限、身份或业务语义。
- Dart 可以做即时输入提示和纯展示预检查，但任何会影响授权、付款、删除、写盘、远端提交、权限授予或领域有效性的判定都必须由 Rust/core/native 重新验证；UI 的 `enabled`、颜色或本地检查不能充当安全边界。
- Core/native/adapter 错误在展示层入口前转换为稳定且可安全显示的错误类型/码；普通 UI 不直接展示 raw exception、stack trace、协议 payload、access token、cookie、密码或内部密钥。用户主动选择并需要显示的文件路径等产品数据不属于此禁令。
- 长任务的重试、幂等、任务所有权和最终状态由 core/service 管理；Dart 只发送开始/取消意图并渲染 core snapshot，不通过 timer、Future 链或页面生命周期偷偷实现第二套业务状态机。
- 评审“Dart 是否足够薄”看职责而不是行数：若一个 page/widget 能在没有 UI 的情况下独立完成业务规则、协议处理、持久化或平台副作用，则该逻辑应下沉。验证必须包含源代码边界检查；发现越界时前向拆分，不以注释或“暂时方便”为例外。

## 颜色规则
- 亮/暗色、Android 动态色和 Windows 材质共用 `ColorScheme` 的 surface/container/on-* 层级；禁止页面硬编码品牌色或截图色。
- selected/hover/focus/pressed/disabled/error 从主题派生且不改变几何；正文对比度至少 4.5:1，颜色不得是唯一状态提示。

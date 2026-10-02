---
name: flutter-app-design
description: '用于 Flutter 或 Material 3 UI、自适应布局、控件、导航、动效、Windows、Android 或 Flutter-Rust 客户端边界发生变化时；要求以回执门控初始化，并按最小分区加载。'
---

## 触发条件

用于 Flutter 客户端 UI、Material 3、主题、控件、导航、页面、自适应布局、动效、Windows/Android 行为及 Flutter-Rust 客户端边界。

首次创建/引导、回执缺失/格式错误/无效/过期、增加请求平台，或执行初始化负责的迁移时必须运行 Initialization。其他任务均为常规维护，要求已有有效且当前的回执，并禁止加载 Initialization。

## 命令

- **初始化**：功能开发前应用“回执门控”。
- **常规**：验证回执，然后应用“分区路由器”。
- **输入**：模板可以加速建立工程，但不能替代真实项目回执；新页面使用 `assets/samples/standard_adaptive_page.dart`，`assets/widgets/` 只取任务需要的组件。
- **本地化**：本文件只由最终英文根文件同步生成，属于非规范镜像；不得作为路由目标或嵌入根文件。

## 规则属性

规则分为**仅初始化**、**持续适用**、**条件/迁移**。每条规则包含 **Priority**、**Scope**、**Conditions**、**Action**、**Evidence**。

## 规则

### 回执门控

**Priority**：关键

**Scope**：初始化、回执有效性、重新初始化。

**Conditions**：上述任一 Initialization 触发条件成立。

**Action**：完整执行 `references/initialization.md`，包括 Verification。`.flutter-app-design-init.json` 只有同时满足 `schemaVersion: 1`、`skillMarker: flutter-app-design@init-1`、`state: complete`、覆盖全部请求平台、`completedChecks` 非空、`projectIdentityMaterialized: true` 才有效；Android 在范围内时还必须有 `androidReleaseSigningMaterialized: true`。回执创建/失效/迁移、签名、身份及其他一次性可执行契约只能由 Initialization 管理。只有全部必需检查通过后才能写入/刷新 complete 回执；失败时停止功能开发且保持回执不变。可复用模板的回执不能作为新工程的有效回执。

**Evidence**：记录触发原因或 valid-current 状态、Verification 结果、覆盖平台、完成检查项，以及回执写入/刷新/保持不变的状态。

### 分区路由器

**Priority**：关键

**Scope**：规范领域路由与最小加载。

**Conditions**：完成回执分类后的每项任务。

**Action**：只按下表路由，不把分区正文复制到根文件。

| 需求 | 加载 |
| --- | --- |
| Initialization 触发 | `references/initialization.md` |
| 架构、主题、Material 3、颜色、Flutter-Rust 边界 | `references/architecture-theme.md` |
| 控件、菜单、对话框、选择、栏、导航 | `references/controls-navigation.md` |
| 页面、设置、主从结构、布局层级 | `references/pages-layout.md` |
| 动效策略、曲线、性能、减少动态效果 | `references/motion-core.md` |
| 拖动、滑动、弹簧、速度、橡皮筋 | `references/motion-gesture.md` |
| 组件/对话框/菜单/Tooltip/Toast Recipe | `references/motion-recipes.md` |
| 页面/侧边栏/内容/主从过渡 | `references/motion-navigation.md` |
| 动效审查、审核、词汇、验证 | `references/motion-review.md` |
| Android/移动端、edge-to-edge、交付、高刷新率 | `references/mobile.md` |
| Windows shell/标题栏、原生输入、桌面交互 | `references/desktop.md` |
| Flutter Web 启动、localhost 冷启动、bootstrap、JS/Wasm 体积 | `references/web-performance.md` |
| 基础问题排查：Acrylic/Mica、DPI、桌面文字、Material 层级、顶栏、标准模板传播 | `references/basic-troubleshooting.md` |

单领域任务只加载根文件、回执和一个最小分区；跨领域任务只加载最小必要集合。常规任务回执有效且当前时，不得仅因某项能力最初由初始化建立就重新加载 Initialization。

**Evidence**：记录回执状态及已加载分区；每个跨领域分区和 Initialization 加载都必须说明实际边界或触发原因。

### 专项职责边界

**Priority**：高

**Scope**：与其他专项技能共享的职责。

**Conditions**：任务涉及工作流/证据、服务器、API、Web、部署，或超出 Flutter 客户端 UI 语义。

**Action**：本技能负责 Flutter 客户端 UI；CodexMax 负责工作流/证据；`server-design` 负责服务器/API/Web/部署。引用对应规范所有者，不复制其规则正文。

**Evidence**：记录 Flutter 分区、外部规范所有者及实际应用的职责边界。

## 工作流

1. 判断 Initialization 或常规任务；检查回执和请求平台。
2. 若触发 Initialization，完整执行回执门控；Verification 失败立即停止。
3. 回执 valid-current 时只应用分区路由器，不加载 Initialization。
4. 保留现有工程/共享原语，并在自适应呈现间共用同一 Widget Tree、状态、模型和回调。
5. 执行所选分区验证和项目 Verification；若初始化状态失效，返回步骤 2。
6. 记录回执状态、分区、验证结果及重新初始化/扩展路由原因。

## 验证

- **结构**：frontmatter 有效；章节顺序正确；恰好三条五属性规则；英文根文件为 UTF-8 且 <= 6144 B。
- **路由**：恰好 13 个可解析 canonical 目标；没有来源/upstream attribution 分区、废弃路由、旧 `motion.md` 或复制的领域正文。
- **回执**：覆盖 current、missing/malformed/stale、增加平台、迁移、Android 条件签名、Verification 失败及模板复用情况。
- **加载**：单领域 = root + receipt + 一个最小分区；跨领域 = 最小集合；触发时完整 Initialization；常规任务不重载 Initialization。
- **本地化**：本文件与最终英文根文件语义等价，非 canonical，且不是路由目标。
- **职责**：Flutter UI、工作流/证据、服务器侧职责各自保留在 canonical 所有者中。

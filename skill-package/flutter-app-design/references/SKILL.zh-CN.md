---
name: flutter-app-design
description: "用于设计或更改 Flutter 或 Material 3 UI、自适应布局、控件、导航、动效、Windows 或 Android 行为，或 Flutter-Rust 客户端职责归属时；强制执行完整的项目初始化，并在后续迭代中依据回执按需加载最少的领域内容。"
---

# Flutter 应用设计

此规范根文件是仅使用英文的索引和路由器。领域规则和数值规则的正文应保留在其参考文件中。常规工作只读取此根文件、项目回执以及最小的相关分区集合。

## 触发条件

此技能适用于 Flutter 或 Material 3 UI、主题和颜色、控件、导航、页面和布局、动画、Windows 桌面外壳行为、Android 或移动端行为、自适应桌面端/移动端工作，以及 Flutter-Rust 客户端职责归属。

首次创建或引导项目、回执缺失、无效或过期、请求添加平台，或执行由初始化负责的迁移时，必须进行完整初始化。

对于具有有效且最新回执的常规迭代，不要重新读取初始化内容。只加载此根文件、回执以及覆盖任务所需的最小领域分区集合。

## 命令

- 初始化路径：完整加载 `references/initialization.md`，并在功能开发前执行其中的完整检查清单。
- 常规路径：验证 `.flutter-app-design-init.json`；当其有效且为最新时，只加载相关领域分区或最小必要分区集合。
- 首选空白基线：`templates/initialized_blank_flutter/` 或 `templates/initialized_blank_flutter.zip`。可复用的模板基线本身并不是有效的项目回执。
- 标准新页面示例：`assets/samples/standard_adaptive_page.dart`。
- 可复用组件：仅从 `assets/widgets/` 中选择功能所需的项目。
- 本地化：根据此最终英文根文件重新生成 `references/SKILL.zh-CN.md`，将其作为独立的非规范阅读辅助材料。绝不要将其本地化正文嵌入此根文件，也不要将其与规范输出合并。

## 规则属性

规则分为：

- **仅初始化**：一次性可执行设置，仅由 `references/initialization.md` 规范负责；
- **持续适用**：持续适用的行为，由匹配的领域分区规范负责；
- **条件式/迁移式**：仅当其记录的失效条件为真时，才完整重新运行初始化。

领域分区可以引用初始化，但不得复制一次性设置。跨分区依赖应引用其规范归属方，而不是复制规则正文。以下每条规则均声明 **Priority**、**Scope**、**Conditions**、**Action** 和 **Evidence**。

## 规则

### 初始化有效性

**Priority**：关键

**Scope**：仅初始化设置，以及条件式或迁移式重新初始化。

**Conditions**：首次创建或引导项目、回执缺失或无效、回执过期、请求添加平台，或执行由初始化负责的迁移。使用预初始化模板并不能免除这些条件。

**Action**：项目回执为 `.flutter-app-design-init.json`。有效性要求初始化架构版本为 `1`、`skillMarker=flutter-app-design@init-1`、`state=complete`、覆盖每个请求的平台、已验证检查项非空、项目身份已经实体化，并且当 Android 在范围内时，Android 发布签名也已经实体化。`references/initialization.md` 负责完整的回执、失效判定、设置、迁移，以及来自每个领域的所有一次性可执行契约。

对于每个初始化触发条件，都应完整加载并执行该文件。使用首选基线时，应验证基线提供的项目，实体化项目唯一身份和所需签名，完成验证，然后才能写入或刷新真实项目回执。可复用基线以及随其提供或用于描述它的任何回执，都不是所创建项目的有效回执。

进行常规工作时，先验证现有回执。如果回执有效且为最新，并且没有任何已知的初始化失效条件为真，则不要读取或重新运行初始化。

**Evidence**：真实回执记录所需的架构版本、标记、完成状态、请求的平台、非空的已验证检查项以及已实体化的项目身份；当 Android 在范围内时，还记录已实体化的 Android 发布签名。初始化或重新运行的证据表明，完整检查清单及其验证已在写入或刷新回执之前通过。

### 分区路由器

**Priority**：关键

**Scope**：持续加载和规范领域归属。

**Conditions**：决定是否需要初始化之后的每个任务。

**Action**：通过以下方式路由，不内联所引用的规则正文：

| 任务需求 | 加载 |
| --- | --- |
| 新项目、引导、回执缺失/过期、添加平台、由初始化负责的迁移 | `references/initialization.md` |
| Flutter/Rust 共享职责归属、Material 3、`ColorScheme`、Escape 分层、基础架构/主题 | `references/architecture-theme.md` |
| 控件、菜单/对话框、导航、选择、类别栏/标签栏、滚动条、分隔线 | `references/controls-navigation.md` |
| 设置页面、主从视图、路由/布局层级 | `references/pages-layout.md` |
| 动画决策、曲线/时序、手势/弹簧、页面/侧边栏过渡、减少动态效果、动画审查 | `references/motion.md` |
| Android/移动端边到边、发布交付/签名连续性、高刷新率 | `references/mobile.md` |
| Windows 外壳/标题栏持续契约、原生命中测试、鼠标/键盘、Acrylic、字体、Escape | `references/desktop.md` |
| Animeko 桌面端源测量数据 | `references/animeko-desktop-layout-data.md` |
| Material Files 对话框动效测量数据 | `references/material-files-dialog-motion.md` |

正常的单领域路径为根文件 + 回执 + 一个分区。仅当请求实质性地跨越多个分区边界时才加载多个分区，并始终选择能够完整覆盖任务的最小集合。不要仅仅因为某个组件最初是在初始化期间配置的就加载初始化内容；仅在出现初始化触发条件时加载它。

**Evidence**：任务证据标明回执状态以及每个已加载分区。超出正常单分区路径的任何分区，或任何初始化加载，都应由实质性的跨领域需求或初始化触发条件来证明其合理性。

### 专业职责边界

**Priority**：高

**Scope**：与其他技能共享的职责归属。

**Conditions**：工作涉及工作流或证据流程、服务器、API、Web、部署，或 Flutter 客户端 UI 语义之外的职责。

**Action**：Flutter UI 规则归属此处。CodexMax 负责任务、工作流和证据流程。`server-design` 负责服务器、API、Web 和部署规则。引用这些规范归属方，不要将其规则正文复制到此技能中。

**Evidence**：支持性说明将 Flutter UI 要求保留在路由到的分区中，并标明工作流、证据、服务器、API、Web 或部署依赖的外部规范归属方。

## 工作流

1. 将任务分类为初始化触发任务或常规迭代。
2. 如果项目已存在，对照此根文件的回执身份和已知失效触发条件检查 `.flutter-app-design-init.json`。
3. 对于首次创建或引导项目、回执缺失、无效或过期、添加平台，或执行由初始化负责的迁移，应在功能开发前完整执行 `references/initialization.md`。在写入或刷新真实回执前完成其中的验证。
4. 当回执有效且为最新时，不要重新读取初始化内容。只加载此根文件、回执以及路由器中最小的匹配分区集合。
5. 优先使用现有项目和共享原语，而不是创建并行抽象。在不同的自适应呈现形式中，保持使用同一套 Widget Tree、状态、模型和回调。
6. 运行相关领域验证和项目验证。
7. 如果出现初始化失效条件，应停止常规工作，返回步骤 3，并且仅在完整初始化通过后刷新回执。
8. 记录回执有效性、已加载分区、相关验证，以及跨领域加载或重新初始化的理由。

## 验证

- Frontmatter 有效，且 `name` 和 `description` 非空；描述使用 `Use when ...` 触发语义。
- 此规范 `SKILL.md` 不包含 CJK 字符，并且保持为仅使用英文的紧凑路由器，而不是庞大的规格说明。
- 章节顺序保持为 Frontmatter、触发条件、命令、规则属性、规则、工作流、验证。
- `## 规则` 下的每条规则都是一个 `###` 条目，并具有粗体的 **Priority**、**Scope**、**Conditions**、**Action** 和 **Evidence** 属性。
- 每个领域的所有一次性可执行规则都仅由 `references/initialization.md` 规范负责；领域分区可以引用这些规则，但绝不能复制它们。
- 以下路由保持可用且不变：`references/initialization.md`、`references/architecture-theme.md`、`references/controls-navigation.md`、`references/pages-layout.md`、`references/motion.md`、`references/mobile.md`、`references/desktop.md`、`references/animeko-desktop-layout-data.md` 和 `references/material-files-dialog-motion.md`。
- 首次项目创建和失效流程要求进行完整初始化、验证基线、实体化项目唯一身份和签名、完成验证，并且仅在成功后创建真实回执。
- 具有有效且最新回执的常规流程绝不重新读取初始化内容，除非初始化失效条件变为真。
- 回执验证保留 `.flutter-app-design-init.json`、初始化架构版本 `1`、`skillMarker=flutter-app-design@init-1`、`state=complete`、请求的平台覆盖范围、非空的已验证检查项、项目身份实体化，以及当 Android 在范围内时的 Android 发布签名实体化。
- 对于正常的单领域工作，加载内容保持为根文件 + 回执 + 一个分区，仅扩展到实质上必要的最小分区集合。
- 领域契约和数值保留在唯一的规范参考归属文件中，不在此处内联。除重新生成 `references/SKILL.zh-CN.md` 外，领域参考文件保持不变。
- `references/SKILL.zh-CN.md` 仅根据最终英文根文件重新生成，作为独立、专用、非规范的阅读辅助材料，并保留相同的触发条件、回执行为、路由表、初始化门控和加载策略。
- `templates/initialized_blank_flutter/`、`templates/initialized_blank_flutter.zip`、它们的清单/哈希以及 README 通过初始化的模板验证：不含机密信息；执行格式化、分析和测试；执行 Windows 调试构建；执行 Android 调试构建；在实体化之前以故障关闭方式处理发布签名；并进行结构化源代码检查。模板基线不是有效的项目回执。
- `assets/samples/standard_adaptive_page.dart` 和 `assets/widgets/` 保持不变，并且只选择功能所需的可复用组件。
- 职责归属保持分离：Flutter UI 归属此处，任务/工作流/证据归属 CodexMax，服务器/API/Web/部署归属 `server-design`。

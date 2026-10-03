---
name: kotlin-app-design
description: >-
  用于创建或更改原生 Android/Kotlin 应用、Jetpack Compose 或 Material 3 UI、
  Android Views 与自定义绘制、导航、状态、数据、后台工作、动效、性能、构建、
  签名或发布行为。强制执行完整初始化，并要求提供已验证的项目回执，同时确保
  常规工作仅加载最少的参考资料。
---

# Kotlin 应用设计

此规范根文件是仅英文的路由器。详细实现规则和数值应保留在各参考分区中。常规迭代仅读取此根文件、项目初始化回执以及任务所需的最小参考资料集合。

## 触发条件

此技能适用于原生 Android/Kotlin 工作，包括 Jetpack Compose、Material 3、Android Views、自定义 `View`/`Drawable` 绘制、自适应 UI、ViewModel/状态流、Navigation Compose、Room/DataStore、WorkManager、网络/仓库、Android 性能、Kotlin/Gradle 配置以及 Android 发布交付。

在以下情况下，必须先执行完整初始化再进行功能工作：新 Android/Kotlin 项目、现有项目首次采用此技能、回执缺失、无效或过期、请求更改命名空间或应用身份、平台、工具链、UI 基线、构建基线、边到边显示或发布签名迁移，或任何其他由初始化负责的迁移。

对于具有有效当前回执的常规迭代，不要重新读取初始化参考。仅加载此根文件、`.kotlin-app-design-init.json` 以及最小的匹配参考分区集合。

## 命令

- 完整初始化路径：完整加载 `references/initialization.md`，并在功能工作之前执行其中的全部检查清单。
- 常规路径：在不加载初始化参考的情况下，根据实际项目验证 `.kotlin-app-design-init.json`，然后仅加载所需的一个或多个参考分区。
- 可复用的自定义 Kotlin 控件：仅从 `assets/widgets/` 中选择任务所需的文件；使用前替换其示例包，并仅保留所选控件需要的依赖项。
- 使用 `scripts/verify_skill.ps1` 验证此技能。
- `references/SKILL.zh-CN.md` 是非规范的中文阅读辅助文件。英文根文件和英文参考文件仍具有权威性。

## 规则属性

规则分类如下：

- **initialization-only**：每个项目身份仅执行一次的设置，其规范归属仅为 `references/initialization.md`；
- **ongoing**：在每个相关实现任务中始终适用的行为，其归属仅为对应领域参考；
- **conditional/migration**：有文档记录的失效条件，要求重新运行完整初始化，而一次性实现主体仍归初始化参考所有。

不要在领域分区中重复一次性设置主体，也不要在此根文件中内联完整的领域规则。即使参考文件以紧凑方式对相关规则进行分组，每条规则仍采用 Priority、Scope、Conditions、Action 和 Evidence 语义。

## 规则

### 完整初始化与回执有效性

**Priority**：严重

**Scope**：项目引导、首次采用技能以及由初始化负责的迁移。

**Conditions**：新项目、首次采用此技能、回执缺失、格式错误、不完整、无效或过期、应用身份变更、请求迁移 Android 平台基线、工具链或 UI 基线、边到边显示基线、构建基线，或者发布签名的实体化或迁移。

**Action**：在功能工作之前，将完整初始化视为阻断式关卡。完整加载并执行 `references/initialization.md`。初始化独占负责项目身份、命名空间和应用 ID、工具链、Compose 与 Material 3 基线、边到边显示基线、发布签名连续性、构建基线以及验证回执的所有一次性规则。项目回执为 `.kotlin-app-design-init.json`。有效回执要求包含 `schema=1`、`skillMarker=kotlin-app-design@init-1`、`state=complete`、非空项目身份、已实体化的 Android 命名空间和应用 ID、已记录的工具链、UI、边到边显示、签名连续性和构建基线，以及非空的已验证检查。仅在初始化验证成功后写入或刷新回执。不要在回执中记录凭据、密钥材料、密码或令牌。

**Evidence**：回执存在、可成功解析、与已实体化的项目及当前由初始化负责的基线相匹配，并且记录的是成功验证后产生的检查结果，而不是从模板或其他应用复制而来的结果。

### 分区路由器

**Priority**：严重

**Scope**：完成初始化分类后的所有 Kotlin/Android 任务。

**Conditions**：每个任务。

**Action**：路由到最小适用集合：

| 任务需求 | 加载 |
| --- | --- |
| 新项目、引导、身份或签名迁移、由初始化负责的基线迁移，或者回执缺失、无效或过期 | `references/initialization.md` |
| 架构、ViewModel、状态/事件所有权、协程、生命周期 | `references/architecture-state.md` |
| Compose、Material 3、主题、内边距、无障碍、Android Views/自定义绘制 | `references/compose-material3.md` |
| 导航、类型化路由、列表、分页、稳定键、自适应/主从式 UI | `references/navigation-lists.md` |
| 仓库/数据边界、网络解析、Room/DataStore、WorkManager、SAF/文件 | `references/data-background.md` |
| 动效决策、手势、减少动态效果、重组/渲染性能、高刷新率 | `references/motion-performance.md` |
| 持续性的 Gradle/Kotlin 构建行为、lint/测试、发布操作、压缩、ABI、产物和验证 | `references/release-build.md` |

常规单领域路径是根文件 + 回执 + 一个参考文件。仅当任务实质性跨越多个边界时才加载多个参考文件。绝不能仅仅因为某个组件最初是在初始化阶段配置的，就加载初始化参考。领域参考仅包含持续性规则和失效触发条件；不得重复由初始化负责的设置主体。

**Evidence**：任务记录应标明回执状态、加载的每个参考文件，以及每个附加分区对应的具体跨领域原因。常规任务记录应确认，在没有适用失效条件时未加载初始化参考。

### 优先使用平台原语

**Priority**：高

**Scope**：Compose UI、Android Views、图形以及可复用微件。

**Conditions**：Material 3、Compose Foundation、AndroidX 或 Android 平台原语能够提供等效的几何形状、视觉效果、交互语义、无障碍能力或行为。

**Action**：使用现有原语。当 Material 3、Compose Foundation、AndroidX 或平台控件存在等效实现时，禁止进行自定义绘制。不要为了视觉新奇而使用 Canvas、自定义 `View` 或自定义 `Drawable` 代码重新创建按钮、开关、滑块、菜单、对话框、导航栏、文本字段、进度指示器或标准表面。仅在确实缺少所需的几何形状、可视化或交互语义时使用自定义绘制。

**Evidence**：每个自定义绘制实现都应说明未满足的需求，以及可用平台原语为何无法简洁地满足该需求。任何获准使用的自定义控件都必须附带无障碍和交互方面的证据。

### 可复用微件资产

**Priority**：高

**Scope**：`assets/widgets/` 下可复用的自定义 Kotlin 控件。

**Conditions**：任务需要现有微件资产提供的行为，并且没有合适的等效 Material 3、Compose Foundation、AndroidX 或平台原语。

**Action**：将 `assets/widgets/` 视为可选择使用的可复用自定义 Kotlin 控件来源，而不是应整体导入的软件包。仅复用任务所需的文件，替换示例包声明，保留有文档记录的契约，并在不重复创建并行控件的前提下调整集成方式。某项资产的存在并不能凌驾于平台原语规则之上。

**Evidence**：实现记录应标明选择的每项资产、复用原因、包适配、所需依赖项以及在目标项目中执行的验证。

### 专项所有权

**Priority**：高

**Scope**：与其他项目技能共享的工作。

**Conditions**：涉及任务工作流/证据、服务器/API/Web/部署、Flutter 或其他专项领域。

**Action**：Kotlin/Android 客户端语义归此处所有。CodexMax 负责任务/工作流/证据机制。服务器/API/Web/部署规则仍归其专项所有者所有。Flutter UI 仍归 Flutter 设计技能所有。引用其他所有者；不要在此处复制其规则主体。

**Evidence**：实现记录应明确所有权边界，并标明跨领域任务所使用的任何专项规则来源。

## 工作流

1. 将请求分类为完整初始化触发条件或常规迭代。
2. 对于现有项目，根据已实体化的项目和当前由初始化负责的基线检查并验证 `.kotlin-app-design-init.json`。
3. 如果需要完整初始化，请停止功能工作，完整加载 `references/initialization.md`，执行其全部检查清单，并在写入或刷新回执前完成所有必需的验证。
4. 如果初始化验证失败，不要将回执标记为完成，也不要继续常规功能工作；保留失败证据，并首先解决初始化失败。
5. 对于常规工作，仅加载此根文件、有效的当前回执以及最小的路由参考集合。除非失效条件成立，否则不要加载初始化参考。
6. 在添加并行抽象或从 `assets/widgets/` 中选择文件之前，检查现有架构、项目约定、平台原语和共享控件。
7. 完成最小而完整的实现，同时遵守已加载参考文件负责的生命周期、状态所有权、无障碍、性能、构建和发布约束。
8. 运行每个已加载参考文件要求的验证，以及适用的项目构建和测试检查。记录回执状态、已加载参考文件、检查、结果以及任何获准使用的自定义控件理由。
9. 如果在常规工作期间出现初始化失效条件，请停止工作，放弃常规分类，并在继续之前执行完整初始化。

## 验证

- 前置元数据包含非空的 `name`，以及以 `Use when` 开头、采用触发条件样式的 `description`。
- 规范根文件不包含 CJK 字符。
- 必需章节保持以下顺序：触发条件、命令、规则属性、规则、工作流、验证。
- 必需的路由参考文件必须以以下确切路径存在：`references/initialization.md`、`references/architecture-state.md`、`references/compose-material3.md`、`references/navigation-lists.md`、`references/data-background.md`、`references/motion-performance.md` 和 `references/release-build.md`。
- `references/SKILL.zh-CN.md` 仍为非规范的阅读辅助文件。
- 可复用资产目录在 `assets/widgets/` 下包含 `README.md`、`AdaptiveSplitHandle.kt`、`WindowPreviewView.kt`、`DefaultAppIconDrawable.kt`、`DesktopWallpaperDrawable.kt`、`AppFilePicker.kt`、`AppOpenWithPicker.kt`、`AppVideoPlayer.kt`、`AppImageViewerEditor.kt`、`AppTextEditor.kt`、`AppMusicPlayer.kt`、`FlutterDesignMotion.kt`、`AppIndependentPageSwitcher.kt`、`AppDesignControls.kt`、`AppSeamlessCard.kt`、`AppDynamicIslandMessage.kt`、`AppWavyProgressIndicator.kt`、`AppAnchoredDropdown.kt` 和 `AppToast.kt`。

- 一次性的项目身份、命名空间/应用身份、工具链、Compose/Material 3 基线、边到边显示、发布签名连续性、构建基线和回执规则仅归初始化参考所有。
- 领域参考包含持续性规则和初始化失效触发条件，但不重复初始化主体。
- 回执验证保留 `schema=1`、`skillMarker=kotlin-app-design@init-1`、`state=complete`、项目身份、已实体化的命名空间/应用 ID、工具链/UI/边到边显示/构建基线、发布签名连续性状态以及非空的已验证检查。
- 缺失、无效、过期、不匹配或无法验证的回执必须以关闭方式失败：在完整初始化成功之前，功能工作始终处于阻断状态。
- 具有有效回执的常规工作绝不重新读取初始化参考，除非某项失效条件变为成立。
- 正常的常规加载内容是此根文件、回执和一个领域参考；每个附加分区都必须记录跨领域理由。
- UI 默认使用 Material 3、Compose Foundation、AndroidX 或平台原语。自定义 Canvas、`View` 和 `Drawable` 代码应保持严格限定；当存在等效原语时不得出现。
- 从 `assets/widgets/` 中选择的文件必须是任务所需的可复用控件，使用目标包，并且不得引入无关的微件资产或依赖项。
- Kotlin 源资产应使用已配置的 D/H 盘工具链，在最小 Android/Compose 固定测试项目中成功编译。
- 必需检查应记录命令或检查标识、结果以及相关失败证据；失败的必需检查不得表示为成功验证。
- 不得在技能或初始化回执中打包凭据、发布密钥材料、密码、令牌、`local.properties` 或机器特定的机密信息。

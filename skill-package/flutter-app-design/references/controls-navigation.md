# Controls and Navigation

> Rule class: **ongoing**. Structural first-run provisioning belongs to initialization.md.

## 控件使用规范
- **规范展示 APK：**顶层固定为“控件 / 页面 / 动画 / 规则”四个入口，不再把设置模板、页面样板或完整动画演示塞回控件目录。“控件”只展示可点击控件目录卡片：竖屏固定每行 2 个，横屏固定每行 4 个；每张卡片点击后进入该控件自己的独立测试页，测试页只承载该控件的真实交互状态。“页面”集中展示标准页面骨架，至少包含可实际进入的标准设置页、列表页和详情页；“动画”集中展示独立页面转场、同路由替换、侧边栏运动、无缝卡片与 Toast 等完整动效；“规则”顶部使用可横向滚动标签栏按 canonical skill 分区切换，正文直接读取并显示对应 `SKILL.md` / `references/*.md` 的原始 Markdown 文本，不复制、摘要或重写。按钮、输入、Chip、菜单、弹窗、文件选择器等控件型 demo 可放在测试页普通 demo surface 中；`NavigationBar`、`NavigationRail`、`AppAdaptiveNavigationBar`、`AppSidebarMasterDetailLayout`、`AppAdaptiveMasterDetailLayout`、`AppPinnedMultiSelectLayout`、Toast host、页面级 FAB 等会拥有/改变页面骨架的控件必须让测试 route 本身成为真实全屏页面并直接使用完整可用 viewport，禁止再套固定高度 `SizedBox`、横向滚动 920×420 画布、maxWidth demo card 或其他“缩小版页面预览”。Flutter Design 自有封装控件必须在目录卡片和测试页使用醒目的“自有”高亮标签，Material/平台标准控件不得冒充自有。

- **导航栏：**`AppAdaptiveNavigationBar`。桌面 `NavigationRail` 与移动 `NavigationBar` 只切换导航呈现，业务 `child` 必须始终处于同一稳定 `Scaffold/Row/Expanded` 内容槽父路径；禁止在 breakpoint 两侧返回两套不同父树并把页面重新挂载，否则会丢失页面 State、主从 explicit selection、表单、滚动与焦点。横屏/桌面 `NavigationRail` 与内容区之间禁止额外 `VerticalDivider`、边框或其他纵向分割线，依靠 surface 与留白表达层级。主导航 destinations 必须在可用高度内垂直居中（`groupAlignment: 0`）；搜索按钮属于顶置全局操作，保持在 Rail 顶部 leading 区（`leadingAtTop: true`），使用 56×56dp 居中点击面与约 28dp 搜索图标，不得因为 destinations 居中而把搜索按钮一起移到中部。

- **侧边栏上下文型主从：**`AppSidebarMasterDetailLayout` 负责完整第二种主从几何与紧凑态上下文侧栏，页面语义遵循 `pages-layout.md`：左侧持续列表/目录/工作区上下文，右侧主要详细内容；宽屏左右 pane 背景都从窗口顶部延伸到底部，左侧 pane 必须允许显式展开/收起，展开约 192ms、收起约 160ms，并保持 sidebar 0.5W / 主要内容 1.0W 的既有视差关系；紧凑宽度下右侧详情仍是当前主页面，左侧上下文只通过应用自己的 sidebar/drawer/pane 入口呼出。`AppSidebarLayout` 仍是相同视差关系的低层运动 primitive：稳定 header + sidebar motion layer + page-content motion layer；其宽度按可用宽度的 28% 解析并限制在 248–428dp，禁止用其运动结构替代 `AppSidebarMasterDetailLayout` 的主从语义，也禁止把 pane header 放到一个跨全宽公共标题层。


- **横屏设置主导航：**`AppAdaptiveMasterDetailLayout`。
- **标题：**`AppPageHeader`。
- **返回按钮：**icon-only Material `IconButton`，命中区至少 48×48dp；桌面 hover/focus 只显示固定 state layer，禁止显示 `Back/back` 文本；可访问名称使用本地化“返回”。
- **页面按钮：**添加、上传等单一页面主操作使用 Material `FloatingActionButton(.extended)` 固定右下，距右/底安全边 24dp（存在底栏时从底栏上沿计算）；颜色固定为比栏色更深的 `secondaryContainer/onSecondaryContainer`，与导航选中指示层同级。其余页面级操作放标题栏 actions；内容局部操作留在所属内容旁，禁止再造悬浮按钮。
- **图标优先：**当一个页面的大部分独立交互项都是按钮/工具动作，或同一操作区出现多项并列动作时，常见且可由 Material 图标明确表达的动作必须优先使用 Material `Icons.*` + `IconButton`、带图标菜单项或控件内图标，替代重复堆叠的文字按钮；如返回、搜索、添加、编辑、删除、刷新、分享、下载/上传、复制/移动、播放控制、排序/筛选、更多操作等。方向相关图标必须使用会随 `TextDirection` 正确镜像的 Material 图标/实现。仅在主确认/提交、陌生或业务专有动作、仅凭图标会产生歧义、以及高风险/不可逆确认时保留显式文字；不得用自造字符、Emoji 或无统一语义的自绘小图标代替 Material 图标。每个 icon-only 操作必须提供本地化 `tooltip`/`Semantics` 名称，普通交互命中区至少 48×48dp。

- **菜单：**`AppAdaptiveActionMenu`、`AppActionMenuItem`、`AppActionSubmenu`、`AppActionMenuDivider`。截图或 2K 参考尺寸只能作为视觉标定，禁止把 448/264/312dp 等参考值写成固定运行时宽度；根菜单与每级子菜单分别按自身图标、文本、shortcut 和 text scale 测量内容宽度，viewport 只作为上限并保留最小可用宽度，普通大屏不得因分辨率变大而同比放大菜单。当前内容驱动基线与 Kotlin Design 同步：行高 36–48dp，水平 padding 以 28dp 为基线并限制在 24–32dp，垂直 padding 以 8dp 为基线并限制在 6–10dp，菜单圆角 12–18dp（14dp 基线）、item 圆角 10–16dp（12dp 基线）、图标 17–20dp（18dp 基线）、图标间距 16–24dp（20dp 基线）、shortcut 间距 12–20dp（16dp 基线），最小宽度最多 176dp，普通最大 360dp，wide 最大 420dp。菜单 surface 四角必须使用同一半径并以抗锯齿裁剪保证左右/上下视觉一致；子菜单必须与父菜单边缘贴合（允许约 1px 重叠消除抗锯齿缝），纵向默认与触发该子菜单的父菜单项顶部对齐，同时保留 Material 的屏幕边缘自动翻转与至少 8dp 安全距。嵌套 popup 的局部 anchor 坐标必须先转换到屏幕/窗口坐标，禁止把父 popup 内的局部 `y` 直接当成全局位置而导致子菜单上漂。根菜单与子菜单使用 Material `MenuAnchor/SubmenuButton` 原生渐显—渐隐动画，关闭也必须保留淡出帧；reduced-motion 时关闭菜单动画并立即达到同一最终状态。
- **菜单类型：**同一类型/方式/来源的选择，桌面用菜单，移动用 Material `AlertDialog`；不同类型功能操作栏两端都用菜单。桌面内容菜单右键、移动长按，并支持 Menu/Shift+F10 与无障碍动作；按钮菜单仍可单击。
- **弹窗：**`showAppMaterialDialog`、`AppMaterialDialogRoute`、`AppMaterialNameDialog`。交互/控件契约在此；仅当任务修改其动画时再加载 `motion-recipes.md` 的精确 Material Dialog transition。
- **多选功能栏：**`AppPinnedMultiSelectLayout`、`AppAdaptiveMultiSelectActionBar`。移动 64dp 底栏的“全选/取消全选”和“已选 N 项”组成左侧固定信息区；复制、移动、删除等其余动作全部作为右侧操作区自动贴右对齐。动作较少时不得紧跟计数文本；动作过多时右侧区域可横向滚动/分页提示，但不得挤压或覆盖左侧信息区。
- **自绘信号控件：**`AppCustomPaintedSignalControl` 仅在标准 Material 控件没有等价几何/语义时允许使用，并与 Kotlin Design 保持同一契约。画布固定为 176×112dp，外轮廓为内缩 1dp 的 28dp 圆角矩形；9dp 圆头弧线半径 42dp，起始角 `pi*0.78`、扫过 `pi*1.44`，半径 47/52dp 之间绘制 6 个等分刻度，旋钮半径 5.5/3.2dp。中央百分比使用 `headlineSmall` + 700 字重，下方 4dp 间距接 `labelMedium`；必须提供 `Semantics` 的 label/value，并用 `RepaintBoundary` 约束重绘范围。不得把它当作替代 `Slider`、`ProgressIndicator` 等现成 Material 控件的通用模板。

- **自绘文件选择器：**`AppFilePickerButton` + `AppFileBrowserPlatform`。文件选择流程必须完全由应用自己的 Flutter UI 绘制和管理：目录位置、上一级、刷新、根位置、文件/文件夹列表、类型筛选、选中状态、确认/取消均属于应用窗口；默认 `IoAppFileBrowserPlatform` 只通过 `dart:io` 枚举应用当前有权访问的真实文件系统，不得调用 `file_selector`、系统文件选择器、Android SAF / `OpenDocument`、Windows Common Item Dialog 或任何会把选择 UI 交给系统的 API。选择结果使用类型化 `AppFileEntry`，业务层受控持有；目录权限/沙盒仍服从操作系统安全边界，访问失败必须在自绘窗口内显示并允许切换到其他可访问位置，不得偷偷回退到系统 picker。该控件属于 Flutter Design 自有控件，展示 APK 必须显示“自有”标签。
- **自绘更多方式打开：**`AppMoreWaysToOpenButton` + `AppOpenWithPlatform`。候选应用窗口必须完全由 Flutter/Compose Material UI 自绘，禁止调用 Android `Intent.createChooser`、系统 Open With、Windows 系统“打开方式”窗口或等价系统 chooser。平台层只允许枚举真实可处理目标并返回类型化 handler 数据；用户在应用自绘窗口选中后，平台层直接定向启动该明确 handler。`MethodChannel`、平台 raw map 解析与 `PlatformException` 转换必须位于 `shared/platform` adapter；handler `id` 只作平台不透明标识，业务层不得硬编码应用名单、猜测可执行文件或把“默认应用”冒充完整列表。
- **媒体与编辑复合控件：**使用 `AppVideoPlayer`、`AppImageViewerEditor`、`AppTextEditor`、`AppMusicPlayer` 作为 Flutter Design 自有 Material 复合控件。视频播放器必须提供播放/暂停、可拖动时间轴、音量/静音、倍速、全屏入口与亮度/对比度/饱和度画面调整；音乐播放器必须提供曲目信息、上一首/下一首、时间轴、音量、随机、循环和播放列表入口；两者只拥有 Material 控制层和类型化状态/回调，解码、音视频同步、字幕、硬件加速、音轨及实际媒体 I/O 必须由宿主通过 adapter 接入 mpv、media_kit、平台媒体栈或现有引擎，禁止把某个解码库写死为设计系统依赖。图片查看器必须实时呈现缩放、90° 旋转、裁剪比例/范围、亮度、对比度、饱和度和重置/应用状态，实际像素导出与文件写入由宿主执行；文本编辑器必须使用 Material 文本输入，至少支持多行编辑、本地撤销/重做、行/字符状态与显式保存回调。四类控件的复杂编辑/播放器页面可以使用普通独立测试页，但不得用静态截图伪造功能；展示页必须实际改变受控状态并验证回调。
- **无缝卡片：**`AppSeamlessCard` 用于低频、可点击的来源卡片连续变成目标 Material Surface。目标不限定为弹窗：既可以是带 scrim/blur 的模态详情，也可以是当前页面中的另一张卡片；后者必须使用非模态 card presentation，不阻塞背景交互，也不添加 scrim/blur。必须从来源卡片真实屏幕 `Rect` 连续插值到实际目标 `Rect` 并同步圆角；来源内容全程按来源尺寸排版、目标内容全程按最终目标尺寸排版，文字禁止随容器缩放或在动画中反复重排，内容交接使用渐隐/渐显与最多轻微位移。关闭严格反向回到同一来源。禁止用一个无来源关系的普通 Dialog scale/fade 冒充该效果；reduced-motion 直接到最终几何或只保留短淡入淡出。
- **Toast：**`AppToastHost` + `AppToastController` 提供底部、右上、上方三类自有通知。底部 Toast 使用圆角胶囊，入场为底部渐显上移并先放大再回到 1.0，多个通知自动上移，最多三条高度可见后滚动；右滑清除，底边生命周期进度，点击通过 `AppSeamlessCard` 展开可选择文本的详情，支持一键复制，详情打开时生命周期暂停、关闭后续跑。右上 Toast 从略大卡片缩回正常体积，正文约 10° 复位并渐显，底边显示倒计时/进度，退出只渐隐；上方 Toast 从中心向左右展开、反向收拢，支持业务自定义点击动作并保留底边进度。所有 Toast 必须可中断/可移除并遵循 reduced-motion。
- **卡片：**仅用于一个独立、需将图文/状态/动作综合突出显示的内容单元；明显包含多项、列表、设置组、导航组或可由分区/间距表达层级的内容禁止套卡片背景，改用普通 surface、分隔线与留白。


- **分类切换栏：**`AppCategoryBar`。
- **分类层级：**一个页面有两级分类时，第一级用分类切换栏，第二级紧贴其下使用与语义匹配的筛选/页面标签栏；超过两级时不继续堆栏，第三层及更深层统一进入 Material 选择弹窗，并显示当前路径和确认/取消。
- **筛选标签栏：**用于同一结果集的筛选，横向 `ListView` 高 54dp，padding `horizontal 12dp, vertical 8dp`，间距 8dp；单选用 `ChoiceChip`，多选用 `FilterChip`，可带 17dp 图标。标签宽随内容，不换行；支持触控、鼠标拖拽、触控板、Shift+滚轮、Left/Right/Home/End，选中后 220ms `easeOutCubic` 滚至完整可见并留 12dp 边距，保存滚动位置。
- **页面标签栏：**用于多个同类型页面。栏高 48dp，标签高 40dp、宽 120–240dp、水平内边距 16dp；图标/关闭按钮 18dp、间距 12dp，顶部圆角 12dp。选中标签下半部必须以同色 surface 和连续轮廓连接下方页面/工具栏：底边无分隔线，左右用 12dp 肩部圆角过渡；未选标签透明，仅 hover 显示 8% state layer。标签过多时横向滚动，交互和 220ms 自动可见沿用筛选标签栏；拖动只改顺序，不改变当前页面状态。
- **垂直滚动条：**`contentExtent = maxScrollExtent + viewportDimension`；内容不超过 3 倍视口时不显示或预留 scrollbar，超过时桌面显示可交互 Material `Scrollbar`，移动使用平台指示；跨阈值不得横移或闪烁。
- **左右比例拖动条：**默认 30:70，左/右最小 320/480dp，间隔 16dp，不满足则单栏。命中区至少 24×96dp；闲置条 4×60dp/r2，hover/focus/drag 为 12×64dp/r6，120ms ease-out。宽度 clamp；越界显示 `clamp(delta×.20, -24, 24)` 阻尼，松开用 `SpringDescription(mass:1, stiffness:420, damping:30)` 在约 220–280ms 回边界。方向键 8dp、Shift 32dp、Home/End 到边界、双击复位并播报比例。

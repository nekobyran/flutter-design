# Motion

> Rule class: **ongoing**. Baseline transition plumbing is installed once by initialization.md; behavior and review rules here remain active.

## 动画规范设计

### 动画决策总则
- **先判断是否应该动画，再讨论怎么动画。**顺序固定为：频率门槛 → 动画目的 → 实现工具 → 动画属性 → 曲线/时长或弹簧 → 可中断/退出 → reduced-motion/输入设备 → 实机 feel-check。禁止先凭感觉挑曲线或先写动画再补理由。
- **频率门槛：**约 100+ 次/日或由键盘快捷键高频触发的动作（命令面板、焦点跳转、核心导航快捷键）默认不做动画，直接切换状态；几十次/日的 hover、列表导航、频繁 toggle 只允许近乎不可感知的快速反馈；偶发的 Dialog、Drawer、Toast、设置详情可用标准动画；首次、成功、庆祝、onboarding 等稀有时刻才允许使用明显的 delight。高频动作“无动画”是正确设计，不是缺失。
- **动画目的必须可命名：**只能为反馈（Feedback）、空间连续性（Spatial consistency）、状态指示（State indication）、避免突兀变化（Preventing a jarring change）、解释功能（Explanation，仅低频展示/引导）或稀有时刻的愉悦（Delight）。如果唯一理由是“更酷”，并且用户会频繁看到，删除动画。
- **功能优先：**用户正在阅读、比较或操作的数据不得为了装饰持续移动。营销/展示页可以有更明显的装饰动效；高信息密度、工具型、生产力界面以稳定、快速、克制为主。
- **不提供一堆动画方案让业务页自己选。**规范应直接确定最符合频率、目的和产品性格的一套；无法仅凭代码判断“感觉”的地方必须标记为需要慢放/逐帧/真机复核，而不是随意发明数值。
- **录屏标定必须跟踪稳定几何锚点。**至少选 1–2 个可重复识别的标题、返回按钮、图标或卡片边缘，逐帧记录 x/y/scale/opacity，并跨多次重复转场取一致趋势；暗场、全局亮度差、单帧截图或只测 opacity 不能证明“没有位移”。若锚点轨迹与先前结论冲突，以轨迹为准并回查历史上观感更成功的实现。
- **项目已有明确录屏标定或 token 时优先复用。**新增 duration、curve、spring 不得形成另一套近似但不同的系统；共性值集中到 motion token/shared transition，页面只引用。

### Flutter 实现选择与性能
- **使用满足需求的最低成本实现。**简单 hover/press/颜色/透明度用 Flutter 自带 implicit animation、`AnimationController`、`FadeTransition`/`ScaleTransition`/`SlideTransition`；可中断、手势驱动、带速度的交互用可重定向 controller 或 spring simulation；禁止仅为一个 fade/scale 引入新的 motion 依赖。
- **高频帧优先动画 transform/opacity/clip。**Flutter 中优先 `Transform`、`FadeTransition`、`ScaleTransition`、`SlideTransition`、`ClipRect/ClipPath` 等不要求整棵布局重新求解的方式。避免在热路径持续动画 `width/height/padding/margin/top/left` 等会反复触发布局的属性；Accordion/Collapse 等没有等价 transform 的语义场景可例外，但必须短时长并只影响必要子树。
- **禁止 `transition all` 思维。**所有动画都要明确列出实际变化属性；`AnimatedContainer` 也不得因为方便而让无关 decoration/constraints 一起变化。
- **禁止从 `scale 0` 出现。**出现/消失一般从约 `.90–.97` 的轻微缩放配合 opacity，默认 `.95–.97`；真实世界对象不应从“数学上的零尺寸”凭空生成。按钮按压可使用 `.95–.98`，默认 `.97`。
- **触发源决定 transform origin。**Popover/Menu/Tooltip/Dropdown 应从触发器方向和锚点产生；在 Flutter 中通过 `Alignment`、锚点 rect、`CompositedTransformTarget/Follower` 或等价几何计算保持来源关系。居中 Modal/Dialog 是例外，可从中心轻微 scale/fade。
- **位移优先相对自身/视口语义而非硬编码像素。**Drawer/Toast/Sheet 的关闭位移应根据组件自身尺寸或 pane rect 计算；主从旋转、独立页等已有真实几何来源时必须使用记录的 rect/constraint，不写死只适配某个分辨率的 px。
- **避免用父级动态变量驱动大量子级 transform。**手势高频更新应尽量只更新被拖拽/被动画的渲染对象，缩小 rebuild/repaint 范围；是否加 `RepaintBoundary` 必须由 profile 结果决定，不允许无脑堆。
- **预设、确定性的动画尽量留在 Flutter compositor-friendly 的 transition；动态、可中断、手势动画才进入逐帧控制。**不要在每帧做不必要 IO、复杂布局或全树 `setState`。

### 曲线与时长
- **曲线决策：**进入/退出默认强 `ease-out`；已经在屏幕上的移动/形变默认 `ease-in-out`；hover/颜色变化使用 `ease`/短 `ease-out`；匀速进度、marquee、hold-to-confirm 进度使用 `linear`。UI 交互禁止使用 `ease-in` 作为主曲线，因为它会在用户最关注的起始阶段故意变慢。
- **强曲线基准：**跨平台语义参考 `ease-out = cubic-bezier(0.23, 1, 0.32, 1)`、`ease-in-out = cubic-bezier(0.77, 0, 0.175, 1)`、drawer/sheet 可参考 `cubic-bezier(0.32, 0.72, 0, 1)`；Flutter 应使用与这些形状对应的 `Cubic` token 或项目已有更精确录屏曲线，不得随手发明近似值。
- **时长预算：**press feedback 约 100–160ms；Tooltip/小 Popover 约 125–200ms；Dropdown/Select/Menu 约 150–250ms；普通 Modal/页面局部过渡通常 200–300ms。Drawer/大 Sheet 因位移距离较大可在约 200–500ms 内按距离/手势合理放宽；营销、演示和解释型动画可更长。日常 UI 超过 300ms 必须有明确理由。
- **感知速度优先于机械相同时长。**用户主动触发后的系统响应应快；需要用户“做决定”的过程可以慢，例如 hold-to-confirm 按住阶段可约 2s linear，但松开/取消应约 200ms ease-out 快速回退。禁止按下和系统响应机械使用完全对称的慢时长。
- **产品性格要一致。**专业工具/仪表盘偏 crisp、短、低 bounce；消费/娱乐产品可以更柔和或略带弹性。一个组件突然使用与全局完全不同的弹性/速度属于缺陷，除非它确实代表不同语义。

### 弹簧、手势与物理连续性
- **用户能直接操纵的对象优先行为而不是预录动画。**Drag/Swipe/Sheet/可抓取浮层必须 1:1 跟随指针/手指，保留用户最初抓取 offset，并在 pointer 离开组件后继续通过 pointer capture/Flutter gesture arena 完成手势；不能只在手势结束时突然播放一个“结果动画”。
- **可中断性是手势动画的硬要求。**动画运行中再次输入时从当前屏幕值继续，不等待旧动画播完；反向时保留连续位置与速度。快速 toggle/toast/list 状态也应从当前值 retarget，禁止每次从 0 重新启动 keyframe/Tween 导致跳变。
- **弹簧默认不弹。**大多数 UI 从临界阻尼/无 overshoot 开始；只有 flick、throw、drag release 等输入本身携带动量时才允许明显 overshoot。可参考 Apple 风格 `duration≈0.5s, bounce≈0.2` 的语义，常见 bounce 约 `.1–.3`；传统 Flutter `SpringDescription` 使用 mass/stiffness/damping 时应由同一 token 维护并通过真机调校。
- **弹簧没有真正固定“时长”。**设计时关注 response/settle feel 与 damping，而不是把 spring 当普通 300ms Tween；对可中断动画需要把当前 velocity 传入后续 simulation，保证甩动后不会突然丢速。
- **Momentum projection：**手势释放后决定 snap/dismiss 目标时不能只看释放位置，要结合 velocity 推断用户“正要去哪里”。快速 flick 可以在距离未过阈值时仍触发 dismiss；距离/耗时形式的速度阈值可参考约 `0.11` 的量级，但 Flutter 项目应按 logical px、设备刷新率与实际组件尺寸真机标定。
- **Rubber-banding：**越界时使用逐渐增强的阻力而不是硬墙。越拖越远，视觉位移增量越小；松手由 spring 回合法边界。已有左右比例拖动条的 `clamp(delta×.20, ...)` 属于这种语义，其他 draggable 也必须保持连续阻尼。
- **手势细节：**press 在 pointer-down 就给反馈，commit 在 release；drag 在很小 hysteresis 后确定方向再 1:1 跟随；一次只跟踪主 pointer，防止第二根手指接管导致跳变；边界允许有摩擦式 over-drag，不要突然停止；竞争手势尽早并行识别并在意图明确后取消输家，减少人为等待。
- **空间连续性：**对象从哪里来就回哪里。Panel 从右侧进入应向右退出；Popover 从 trigger 产生也应向 trigger 收回；可逆 transition 的路径必须镜像。是否使用完全相同的 easing 要服从具体交互时序（例如 Google Play 页面 pop 有自己的前/背景交接），但空间方向不能乱。

### 常见组件 Recipe
- **Button/Press：**pointer-down 立即反馈，通常 `scale .97`，约 100–160ms；仅改变 press state，不用弹跳。`scale()` 应连同图标/文字一起压下，读起来像一个整体实体。
- **Menu/Popover/Select：**从 trigger-origin 轻微 `scale .95–.97 + fade`，约 150–250ms；关闭保留可见渐隐帧，快速重复开关必须可 retarget。菜单已有 `AppAdaptiveActionMenu` 规范优先。
- **Tooltip：**约 125–200ms 的轻 scale/fade；第一次允许防误触 delay，但一组相邻 Tooltip 中一个已经显示后，随后 hover 相邻项应缩短/取消 delay 和动画，让工具栏保持快速。
- **Dialog/Modal：**中心 `scale .96` 左右 + fade，backdrop opacity 同步，约 200–300ms；大面积 Modal 可在合理理由下更长但仍须快速响应。Esc/返回必须走统一路由退出动画。
- **Drawer/Sheet：**沿自身尺寸完全离屏/入屏，优先使用相对自身高度/宽度；大位移可使用 drawer curve，手势接管后切换为 1:1 drag + spring settle，不继续固定 duration tween。
- **Toast：**出现/消失走相同空间方向，opacity 与 translate 协调；Toast 可能快速堆叠/撤销，所以必须使用可中断、可 retarget 的状态动画，禁止每次新增都从初始 keyframe 强制重播。Toast personality 若设计成更优雅可有比普通 dropdown 略慢的特例，但需要整体一致和真机 feel-check。
- **Accordion/Collapse：**这是允许高度参与动画的少数场景；只动画实际内容高度/clip 与 opacity，约 200ms，尽量先测量 target extent，禁止长时间 layout animation。
- **Stagger：**低频的一组内容进入可按约 30–80ms/item 错开，最多只对少量首屏重点项使用；stagger 永远是装饰，动画期间不能锁交互。高频列表和用户持续滚动的内容禁止每次重播 stagger。
- **Hold-to-confirm：**按住阶段进度可约 2s linear，松开/取消约 200ms ease-out；进度应是真正的状态/安全反馈，不是装饰。可用 clip/reveal 表达，press 同时保留轻微物理反馈。
- **Tab/Segment 指示器：**移动 indicator/clip 作为一个整体比同时插值多组文字/背景颜色更稳；位置变化用短 `ease-in-out`，必须从当前 indicator rect 连续移动，不能闪回初始位置。
- **Scroll reveal：**仅营销、演示、规范样板或真正低频重点内容使用，功能型日常列表禁止为了“更活”逐项 reveal。项目现有样板的重点内容首次达到 15% 可见且越过视口底部上方 60dp 时可使用 opacity 0→1、Y 40→0、800ms ease-out；同组最多 4 项、每项 150ms，仅播放一次。该 800ms 是低频展示特例，不可外推到普通 UI。
- **Scroll scale reveal：**同样只用于低频媒体/单个重点卡片，可 opacity 0→1、scale .95→1、800ms ease-out，且不得和 40dp 上移动画同时叠加。
- **Crossfade 难以自然时：**先调时序/opacity；若仍明显看到两个状态“重影”，可在交接中使用非常轻的 blur 帮助视觉融合。blur 必须克制且性能可接受，禁止把重度 blur 当万能遮羞布。
- **Drag-to-dismiss：**直接跟手、保存 velocity、允许摩擦式越界、release 后根据位置+速度决定 dismiss/snap，并用带当前 velocity 的 spring settle；支持中途反向和再次抓取。

### 本项目页面与布局动画
- **独立页面：**普通独立页优先使用 `MaterialPageRoute` + 全局 `AppIndependentPageTransitionsBuilder`，只有主从横竖屏 morph 等确实需要自定义 route 的场景才使用 `AppIndependentPageRoute`。以用户提供的 Google Play 原始录屏和历史成功基线 `a81f07d` 为准：这是**横向 shared-axis + fade-through**，不是纯 fade。push 必须保留已验证成功的 260ms 模型：新页从 `+0.16W → 0`，旧页从 `0 → -0.16W`，motion 使用 `easeInOutCubicEmphasized`；旧页 opacity 必须延长到约前 58% 才完成淡出，新页必须从首帧开始、在 0%–85% 使用 `easeOutCubic` 渐显，二者需要有真实重叠，禁止新页文字延迟出现，也禁止进入时出现前后景都接近透明、只剩 route surface 的闪烁；横向位移必须使用像素对齐的 transition，把实际 translate 吸附到设备物理像素网格，并对文字密集页保留 repaint boundary，禁止普通 fractional `SlideTransition` 造成中文/文本亚像素闪烁。pop 不能机械镜像 push：约 300ms，前景详情在最前约 22% 快速 `0 → +0.16W`，约前 26% 使用 `easeOutSine` 淡出；底层原页从 `-0.16W → 0` 使用全程 `easeInCubic` 长尾归位，并在约 15% 后逐步恢复 opacity。普通 Material route 必须让真实 `secondaryAnimation` 驱动旧页；自定义 route 必须通过 delegated outgoing transition 补齐下层 shared-axis，禁止只动画前景。**页面内容可以淡出，但 route surface 不能一起消失**：outgoing 内容层下面必须始终保留与页面主题一致、alpha=1 的 surface underlay，任何 push/pop 中间帧都禁止暴露 `Navigator`、窗口或引擎默认黑底；特别要覆盖“旧内容已接近 0、新内容仍接近 0”的 fade gap。仅有最终状态或 opacity 数值不能算通过，测试必须同时断言前景/背景中间帧的 `opacity + Offset`，并在 fade gap 断言不透明 surface 仍存在。reduced-motion 时移除长位移并退化为短 crossfade/立即终态。
- **侧边栏展开/收起：**用户参考视频约 62.5fps，当前样板标定 open 约 192ms、close 约 160ms；同一 controller 同时驱动 sidebar 与正文，sidebar 位移量 `0.5W`、正文位移量 `1.0W`，形成稳定的二比一视差。header 不参与位移。不得改成 sidebar 自己滑完整 `W`、正文静止的传统 Drawer，也不得通过宽度动画让标题/返回发生 layout shift。reduced-motion 时取消 parallax 并直接到最终布局。
- **键盘触发的高频页面动作：**若同一独立页/面板是通过高频快捷键打开，按频率门槛可进一步取消完整 fade-through 或缩短为近乎即时 fade，不得强制播放完整路由动效。
- **从页面/同路由：**横屏主从布局切换右侧 detail 与侧边栏/NavigationRail 切换顶层页面必须**调用同一个共享 `AppContentPageSwitcher` 源码与同一组参数**，当前统一为约 220ms `AnimatedSwitcher + FadeTransition`。禁止为 detail 另写 interval、curve 或另一套 switcher，避免两种“切页面”节奏分叉；仅被替换的页面内容变化，master、外层 detail surface、导航和窗口框架保持不动；reduced-motion 时同一共享实现收敛为即时替换。
- **主从横竖屏转换：**服从“主从结构页面设计规范”的真实 pane rect 和 explicit selection。横→竖从旧 detail pane 几何位置覆盖到全屏；竖→横从全屏反向收拢到新的 detail pane rect，动画期间不能丢 State/ScrollController/focus，不能因为 breakpoint 重挂载而中断。
- **可点击卡片悬停：**仅独立、可点击、低频卡片允许轻微上移/阴影增强；一般控制在约 120–200ms、位移不超过 4dp。列表、菜单、按钮、设置项和导航项禁止 hover 抬升；高频 hover 只做 state layer 或极轻反馈。
- **局部状态：**hover/focus/pressed/展开/选择通常 80–200ms，响应性优先，默认 `ease-out`/短 `ease`；禁止用 `ease-in` 延迟起步，禁止无语义循环、弹跳或人为 delay。

### 可访问性、输入设备与多模态反馈
- **Reduced motion 必须与动画一起交付。**不是“全部关闭反馈”，而是去除可能引发不适的位移、弹簧、parallax、overshoot、长距离 scale/scroll motion，保留短 opacity/color/focus/state transition 维持可理解性。大页面过渡可退化为短 crossfade 或直接到终态。
- **Hover motion 只对真正支持 hover 且是精确指针的桌面环境启用。**触摸设备不能因为 tap 产生伪 hover 动画；Flutter 按 `MouseRegion`/pointer kind/平台能力区分，而不是仅按屏幕宽度判断。
- **大面积运动要更克制。**避免全屏背景持续移动、慢速无限往复、频繁亮度突变；大对象长距离移动时可降低视觉重量/透明度并快速 settle，不能让主要阅读内容持续漂移。
- **声音/震动/视觉若组合，必须同一因果事件、同一时间点触发。**只在成功、错误、commit、snap 等有价值节点使用，不能每个小动画都叠 haptic/sound；任何通道缺失都不能破坏核心语义。

### 动画审查与机会发现
- **审查默认严格，不以“能跑”为通过。**每个动画都检查：目的与频率、曲线与时长、物理来源/空间路径、可中断性、性能、可访问性、与产品 motion token/性格的一致性，以及是否本来就不该动画。
- **看到以下模式直接列为高优先级问题：**高频/键盘动作仍播放明显动画；`ease-in` UI；无理由 >300ms 日常 UI；从 `scale 0` 出现；trigger-anchored surface 从中心长出；频繁元素用不可重定向 keyframe；对大范围 layout 属性逐帧动画；每帧重建大树；缺 reduced-motion；触屏伪 hover；enter/exit 空间方向不一致；所有列表项同时重动画；同项目散落多套近似 curve/duration。
- **修复优先级：**先删除不该有的动画 → 缩短/减小位移和属性数量 → 修曲线/时长 → 修 origin/空间路径 → 改为可中断 controller/spring → 缩小 rebuild/repaint → 补 reduced-motion/输入设备 gating → 最后才做精细 polish。
- **寻找新动画机会时要克制。**整 app 最多优先提出少量高收益点：press 无反馈、状态瞬移、空间来源不清、少见成功/首次场景没有任何过渡。大多数“能动画”的地方应该被拒绝；禁止为了让页面显得“活”而给每个组件加运动。
- **审查现有工程先做 motion map：**识别共享 curve/duration/spring token、所有 `AnimationController`/Tween/implicit animation、route transition、gesture animation、reduced-motion 分支以及高频入口。必须扩展现有 token，不另起平行体系。
- **改动计划必须自包含：**明确文件/组件、当前问题、目标曲线/时长/spring、现有 token、具体步骤、禁止改动边界、机械验证和 feel-check；不能只写“换一个更好的 easing”。如果代码结构已漂移，不允许执行者自行猜测。

### 动画术语统一
- **出现/消失：**Fade in/out=透明度进入/退出；Slide in/out=从方向位移进入/退出；Scale in/out=轻微缩放配合出现/消失；Pop in=带少量 overshoot 的出现；Reveal=通过 clip/mask 逐步露出；Enter/Exit=组件挂载/卸载的进出场阶段。
- **时序：**Keyframes=预定义关键帧序列；Tween/Interpolation=在起止值间插值；Stagger=同组元素错开起始时间；Orchestration=多个动画作为一个时序整体协同；Delay=开始前等待，仅在防误触/解释时使用，不能作为“高级感”。
- **状态与形变：**Crossfade=两个状态透明度交接；Morph=形状/内容连续变形成另一状态；Shared-element transition=同一视觉对象跨页面/位置连续移动和变形；Layout animation=布局位置变化时保持对象连续；Origin-aware animation=动画锚点来自触发器而非默认中心。
- **滚动与页面：**Scroll reveal=进入视口时一次性出现；Scroll-driven=进度直接由滚动位置驱动；Parallax=前后层以不同速度产生深度（功能型 UI 默认禁用）；Page transition=路由页面过渡；View/shared transition=跨状态连接同一对象。
- **交互反馈：**Hover effect、Press/Tap feedback、Hold-to-confirm、Drag、Drag-to-reorder、Swipe-to-dismiss、Rubber-banding、Shake/Wiggle、Ripple。命名时优先使用这些标准词，避免“那个弹一下/那个滑过去”的模糊描述。
- **曲线：**Ease-out=快起慢收；Ease-in-out=两端慢中间快，适合屏幕内 A→B；Ease=轻量通用状态；Linear=恒速，仅适合真实进度/循环。Ease-in 在本规范的日常 UI 中视为禁用。
- **物理：**Spring=基于弹簧行为的连续运动；Damping=抑制振荡程度；Bounce/Overshoot=越过目标后回弹；Momentum=释放后携带速度；Velocity=速度与方向；Perceptual duration=视觉上“已经结束”的时间；Interruptible animation=中途可抓取/反向且从当前值继续。
- **循环与环境动效：**Marquee、Loop、Alternate/Yoyo、Orbit、Pulse、Float、Idle animation 都属于持续注意力消耗，业务工具 UI 默认不用；只有明确的品牌/展示/加载语义才能启用，并受 reduced-motion 约束。
- **视觉修饰：**Blur=在短交接中软化重影；Clip-path/Clip=硬边裁切 reveal；Mask=带软边/渐变的 reveal；Before/after slider=拖动裁切两层内容；Line drawing=路径逐步绘制；Text morph=字符级变化；Skeleton/Shimmer=加载占位；Number ticker=数字滚动；数字动画必须使用等宽/tabular digit，避免宽度跳动。

### 动画验证
- **慢放是强制 feel-check 工具。**对新 route、spring、drag、复杂 crossfade 至少用 2–5× 慢速或测试时间轴检查：起止是否突然、origin 是否正确、opacity/transform 是否同步、前景/背景是否出现空白或双重曝光。
- **关键动画要逐帧断言。**不仅测试最终 state，还要对 1–2 个中间时间点断言 opacity、offset、scale/rect 关系；返回动画必须单独测，不能假设 `reverse()` 就等于正确 pop。
- **手势必须真机。**Drag/Swipe/Sheet/高刷 motion 至少在真实触控设备上测试抓取、反向、velocity、边界阻尼和 60/90/120Hz 下的连续性。模拟器只作为补充。
- **性能用 profile/release 判断。**Debug 卡顿不能直接当最终结论；同时不能因为 release“看起来不卡”就忽略每帧大布局/大 rebuild。需要结合 Flutter performance overlay/DevTools frame chart 定位 UI/Raster spike。
- **隔天/重新打开再看。**动画属于感知质量，开发时连续观看容易适应错误时序；最终发布前至少在正常速度、reduced-motion、鼠标/触摸和返回方向重新复核。
- **来源说明：**本节在保留本项目 Google Play/Material/Flutter 专用规则的基础上，完整吸收并 Flutter 化整理 Emil Kowalski `skills` 仓库中与动画直接相关的 `animate`（含常见 recipes）、`review-animations`、`improve-animations`、`find-animation-opportunities`、`animation-vocabulary`、`emil-design-eng` 动画原则及 `apple-design` 的流体/手势运动原则；实现时以本技能的 Flutter 语义和本项目已有明确录屏标定为最终落地形式。

import 'package:flutter/material.dart';

class ShowcaseStandardScope extends InheritedWidget {
  const ShowcaseStandardScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool isEnabled(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<ShowcaseStandardScope>()
            ?.enabled ??
        false;
  }

  @override
  bool updateShouldNotify(ShowcaseStandardScope oldWidget) {
    return enabled != oldWidget.enabled;
  }
}

@immutable
class ShowcaseUsageStandard {
  const ShowcaseUsageStandard({
    required this.useWhen,
    required this.avoidWhen,
    required this.interaction,
    required this.layout,
    required this.motion,
    required this.adaptive,
  });

  final String useWhen;
  final String avoidWhen;
  final String interaction;
  final String layout;
  final String motion;
  final String adaptive;

  static const _fallback = ShowcaseUsageStandard(
    useWhen: '仅在组件语义与当前任务一致时使用。',
    avoidWhen: '禁止为了装饰或视觉统一强行套用不匹配的控件。',
    interaction: '使用 Material 原生状态、语义和输入模型。',
    layout: '尺寸由内容、可用空间和共享设计令牌共同决定。',
    motion: '只保留能解释状态或空间关系的短动效，并支持减少动态。',
    adaptive: '同时覆盖触摸、键鼠、文本缩放和窄宽度布局。',
  );

  static const Map<String, ShowcaseUsageStandard> _byTitle = {
    'Material 3 按钮层级': ShowcaseUsageStandard(
      useWhen:
          'Filled 用于唯一主操作；Tonal 用于次要强调；Outlined/Text 用于普通或低强调动作；IconButton 用于明确图标动作。',
      avoidWhen: '同一区域禁止堆多个同层级主按钮，也不要自绘已有 Material 等价按钮。',
      interaction: '按下立即显示 state layer；禁用态必须不可触发；纯图标按钮必须提供 tooltip/语义名称。',
      layout: '触控命中区至少 48×48dp；文本按钮宽度随内容，不用固定像素拉伸。',
      motion: '按压反馈约 100–160ms，可轻微 scale .97；禁止弹跳和长延迟。',
      adaptive: '触摸与鼠标使用同一业务回调；键盘 focus 可见，文本放大后允许自然增高。',
    ),
    '选择、范围与输入': ShowcaseUsageStandard(
      useWhen:
          'Switch 表示即时开关；Slider 表示连续范围；ChoiceChip 表示少量互斥选项；TextField 输入自由文本。',
      avoidWhen: '禁止用 Switch 表示“提交”动作，也不要用 Slider 选择离散且需要精确命名的少量值。',
      interaction: '状态变化必须即时可见；输入保留焦点、键盘操作和错误提示，选中状态不能改变几何。',
      layout: '相关选择按同一分组排列；输入框使用 Material InputDecoration，不手写边框。',
      motion: '局部状态 80–200ms；滑块跟手，不增加人为延迟。',
      adaptive: '支持触摸、鼠标拖动和键盘；窄屏自动换行但不压缩可点击区域。',
    ),
    '自绘控件': ShowcaseUsageStandard(
      useWhen: '仅当 Material 没有等价控件且视觉编码本身承载信息时使用 CustomPainter。',
      avoidWhen: '按钮、菜单、列表、输入和普通状态展示禁止为了风格统一改成自绘控件。',
      interaction: '自绘区域必须包 Semantics；交互仍交给外层 Material/Focus/Ink 或明确手势模型。',
      layout: '绘制范围必须有固定边界或父约束，不在无限画布上绘制；尺寸随内容和断点有界。',
      motion: '只重绘局部 RepaintBoundary；进度变化可短动画，禁止全页 repaint 或循环装饰动画。',
      adaptive: 'DPR、文本缩放、高对比度和屏幕阅读器都要可用；颜色必须取自 ColorScheme。',
    ),
    '独立可点击卡片': ShowcaseUsageStandard(
      useWhen: '仅用于一个独立、需要把图标/说明/动作作为整体突出的内容单元。',
      avoidWhen: '列表项、设置项、菜单项和普通导航组禁止逐项卡片化。',
      interaction: '整卡可点击，hover/focus 只改变状态层或极轻抬升；内部动作必须避免命中冲突。',
      layout: '内容内边距约 20–24dp；卡片数量少且彼此独立，普通列表用留白和 Divider。',
      motion: '桌面 hover/focus 上移不超过 4dp，约 120–200ms，退出严格反向。',
      adaptive: '触屏不产生伪 hover；键盘 focus 与屏幕阅读器需能识别整卡动作。',
    ),
    '页面级主操作': ShowcaseUsageStandard(
      useWhen: '添加、上传、创建等单一页面主操作使用 FloatingActionButton(.extended)。',
      avoidWhen: '局部内容动作、多个并列操作或危险确认动作禁止全部塞进 FAB。',
      interaction: '主操作始终可预测；图标与文字表达同一动作，禁用时给出原因或移除入口。',
      layout: '固定右下安全边 24dp；有底栏时从底栏上沿计算，不遮挡内容。',
      motion: '仅使用标准 Material FAB 状态反馈，不做循环、弹跳或跨屏漂移。',
      adaptive: '移动和桌面共享动作语义；窄屏可改普通 FAB，仍保留无障碍名称。',
    ),
    '自适应动作菜单': ShowcaseUsageStandard(
      useWhen: '同一来源的一组次要操作、更多操作或层级动作使用共享自适应菜单。',
      avoidWhen: '页面主操作、持续可见状态切换和少量必须直接发现的动作不应藏进菜单。',
      interaction: '按钮单击打开；桌面右键/Menu/Shift+F10 与移动长按共享动作模型；子菜单支持键盘。',
      layout:
          '宽度按内容测量并受 viewport 上限约束；四角同半径，子菜单默认与父菜单边缘零间隙贴合，只有接近屏幕边缘才由平台菜单定位避让。',
      motion: 'Material 渐显/渐隐约 150–250ms；关闭必须保留可见退出帧，减少动态时立即收敛。',
      adaptive: '桌面优先菜单，移动同类型选择可用 Material Dialog；文本缩放时行高和宽度有界增长。',
    ),
    '官方 Material 改进弹窗': ShowcaseUsageStandard(
      useWhen: '需要用户确认、命名、选择或处理阻断性信息时使用 Material Dialog。',
      avoidWhen: '轻量提示、无决策信息和可直接在页面内完成的操作禁止弹窗化。',
      interaction: 'Esc/返回关闭一层；输入校验失败时保持弹窗；危险动作必须清楚命名。',
      layout: '内容宽度受视口约束，actions 语义明确；不嵌套多层 Dialog。',
      motion: '中心轻 scale + fade；退出短于进入；减少动态时零位移或即时终态。',
      adaptive: '触摸、键盘、屏幕阅读器都能完成全部动作，焦点进入后限制在弹窗层。',
    ),
    '定位与分区': ShowcaseUsageStandard(
      useWhen: 'Popover/Menu 需要说明触发源位置、屏幕边缘翻转和逻辑分区时使用。',
      avoidWhen: '禁止用空白字符、伪元素或额外卡片制造菜单分隔。',
      interaction: '浮层从触发点产生；靠近边缘时自动翻转，不遮断触发关系。',
      layout: '分区使用单条 Divider；浮层与屏幕边缘至少 8dp。',
      motion: 'origin-aware 轻 scale/fade，退出回到触发方向。',
      adaptive: '鼠标位置、触点位置和键盘触发器都必须能给出正确锚点。',
    ),
    '可操作选择列表': ShowcaseUsageStandard(
      useWhen: '需要对同类项目进行单项或批量选择时使用 Checkbox + ListTile。',
      avoidWhen: '普通导航列表或只需打开详情的列表禁止默认进入多选态。',
      interaction: '点击行或 Checkbox 切换同一选择状态；初始不预选，选择计数实时更新。',
      layout: '普通列表流 + Divider/留白，不逐项圆角卡片；选中只改状态层。',
      motion: '选择反馈短且不改变行高；批量栏出现/消失约 160ms。',
      adaptive: '支持键盘、触摸与语义选择；大文本下 Checkbox 命中区仍至少 48dp。',
    ),
    '固定底部批量操作': ShowcaseUsageStandard(
      useWhen: '已有真实多选状态且需要持续可达的批量动作时使用固定操作栏。',
      avoidWhen: '未选择任何项目时禁止占位显示；不要把普通页面导航放入批量栏。',
      interaction: '全选/取消全选与“已选 N”固定左侧，其余动作右对齐；清空选择后自动隐藏。',
      layout: '移动端全宽 64dp 且无圆角；桌面贴内容底边并保留内容底部空间。',
      motion: '160ms fade + 轻微上移；滚动页面时栏位置本身不漂移。',
      adaptive: '桌面可折叠菜单，移动动作过多时仅右侧动作区横向滚动。',
    ),
    '动作区与可访问性': ShowcaseUsageStandard(
      useWhen: '批量动作数量超过移动端可视宽度或需要键鼠等价操作时使用。',
      avoidWhen: '禁止压缩或覆盖左侧全选/计数信息区，也不要只靠图标颜色表达危险动作。',
      interaction: '移动单击执行、长按显示文本；桌面保留菜单、快捷键和语义动作。',
      layout: '隐藏动作存在时最右显示前进控制，每次滚动约 72% 可视宽度。',
      motion: '动作区滚动 220ms easeOutCubic；栏自身出现/隐藏沿用统一 160ms。',
      adaptive: '触摸、鼠标、键盘和屏幕阅读器必须覆盖同一动作集合。',
    ),
    '自适应主导航': ShowcaseUsageStandard(
      useWhen: '应用有稳定顶级目的地时，宽屏用 NavigationRail，紧凑宽度用 NavigationBar。',
      avoidWhen: '页面内部筛选、临时步骤和主从左栏禁止冒充顶级导航。',
      interaction: '目的地模型、索引和回调跨断点保持一致；切换不丢页面状态。',
      layout: '桌面 destinations 垂直居中；搜索等全局动作固定 leading；Rail 与内容间无额外 Divider。',
      motion: '顶级页面只替换内容槽，不让整个窗口框架跟着移动。',
      adaptive: '断点只改变导航呈现，不重建业务父树；键盘 focus 顺序与视觉顺序一致。',
    ),
    '侧边栏控件': ShowcaseUsageStandard(
      useWhen: '需要可收起的辅助目录/项目栏，同时保持页面主内容上下文时使用。',
      avoidWhen: '顶级应用导航、临时 Dialog 和移动端简单返回层级不使用该侧边栏模型。',
      interaction: '展开/收起由同一 controller 驱动；标题与返回按钮全程保持全局坐标。',
      layout:
          '左侧栏约占视口 28% 且 248–428dp 有界；正文移动完整 sidebar 宽 W；sidebar 自身只移动 0.5W，禁止用 width 动画挤压正文。',
      motion:
          'open 约 192ms、close 约 160ms，0.5×/1.0× 视差；sidebar surface 使用自绘右边缘/渐变，不随内容 repaint；减少动态时直接到终态。',
      adaptive: '宽度按 viewport 有界自适应；触摸与鼠标使用同一 toggle 语义。',
    ),
    '一级分类栏': ShowcaseUsageStandard(
      useWhen: '同一页面内少量、稳定、互斥的一级内容分类使用 AppCategoryBar。',
      avoidWhen: '不要把应用顶级导航或连续浏览的规范目录做成分类切页；超过两级不继续堆栏。',
      interaction: '点击/键盘切换分类；选中文字字号和字重不跳变。',
      layout: '栏固定在所属页面标题下；下划线严格跟随文本宽度。',
      motion: '指示器短 ease-in-out，从当前位置连续移动，禁止闪回初始位置。',
      adaptive: '标签过多时横向滚动并保证当前项完整可见；支持键盘方向键。',
    ),
    '筛选标签栏': ShowcaseUsageStandard(
      useWhen: '同一结果集的单选筛选使用 ChoiceChip，多选筛选使用 FilterChip。',
      avoidWhen: '页面导航、批量选择和自由文本输入不要用筛选 Chip 替代。',
      interaction: '选中后保持结果集上下文；支持触摸、鼠标拖拽、触控板和方向键。',
      layout: '栏高 54dp，水平 12dp/垂直 8dp，标签间距 8dp，宽随内容且不换行。',
      motion: '选中后 220ms easeOutCubic 滚至完整可见并保留 12dp 边距。',
      adaptive: '保存滚动位置；文本放大时控件有界增高，不裁切标签。',
    ),
    '页面标签栏': ShowcaseUsageStandard(
      useWhen: '多个同类型工作页面需要在同一工作区并行切换时使用。',
      avoidWhen: '普通筛选、应用顶级导航和少量设置分组禁止使用页面标签。',
      interaction: '点击切换，关闭按钮只关闭对应页；拖动只改顺序不改变当前内容状态。',
      layout: '栏高 48dp；标签高 40dp、宽 120–240dp；选中标签与下方 surface 连续连接。',
      motion: '位置变化短 ease-in-out；自动可见沿用 220ms 滚动。',
      adaptive: '标签过多横向滚动；键盘与屏幕阅读器可访问当前页和关闭动作。',
    ),
    '第三级进入选择弹窗': ShowcaseUsageStandard(
      useWhen: '页面已经有两级分类且仍需进入更深选择时，以 Material Dialog 承载第三级。',
      avoidWhen: '禁止继续叠第三条、第四条分类栏造成层级噪声。',
      interaction: '弹窗显示当前路径并提供确认/取消；Esc/返回只退出这一层。',
      layout: '选项使用语义匹配的 Radio/Checkbox/List，不再造新的横向标签栏。',
      motion: '沿用统一 Dialog 动效；减少动态时取消 scale/位移。',
      adaptive: '移动和桌面共享选择模型；键盘焦点限制在 Dialog。',
    ),
    '可调整主从布局': ShowcaseUsageStandard(
      useWhen: '宽屏需要同时查看主列表与详情且用户有价值地调整两栏比例时使用。',
      avoidWhen: '窄屏、简单侧边栏或不需要同时对照的页面不强制双栏。',
      interaction: '支持拖动、双击复位、方向键、Shift+方向键、Home/End，并保留当前选择。',
      layout: '默认 30:70；左/右最小 320/480dp；不满足时退化单栏。',
      motion: '拖动 1:1 跟手；越界阻尼，松开用约 220–280ms 临界弹簧回边界。',
      adaptive: '断点变化保持详情状态、滚动和焦点；键盘操作必须有语义提示。',
    ),
    '独立滚动与滚动条阈值': ShowcaseUsageStandard(
      useWhen: '内容确实超过多个视口且桌面需要直接拖动滚动条时使用 Material Scrollbar。',
      avoidWhen: '短内容不显示或预留滚动条；页面主滚动不要再套无意义的纵向内滚动。',
      interaction: '桌面滚动条可拖动；滚轮、触控板与触摸仍操作同一 ScrollController。',
      layout:
          'contentExtent = maxScrollExtent + viewportDimension；超过约 3× 视口才显示。',
      motion: '滚动本身跟随输入，禁止为常规滚动增加固定时长补间。',
      adaptive: '移动使用平台滚动指示；跨阈值不得导致内容横移或闪烁。',
    ),
    '表面层级与标题所有权': ShowcaseUsageStandard(
      useWhen: '需要表达页面、主从 pane 和内容 surface 的所有权与层级时使用。',
      avoidWhen: '禁止靠卡片堆叠、重复标题或多余 Divider 替代清晰页面结构。',
      interaction: '标题属于稳定页面/Pane，不随内部内容滚动或临时状态漂移。',
      layout: 'surface → surfaceContainerLow 等语义层级配合留白；主从标题高度保持一致。',
      motion: '标题与固定框架不参与内容替换动画。',
      adaptive: '窄屏把主/从变成独立层级，宽屏才并列；语义标题层级保持一致。',
    ),
    '独立页面 Google Play 转场': ShowcaseUsageStandard(
      useWhen: '真正进入新的独立路由、需要表达前后页面空间关系时使用。',
      avoidWhen: '同路由筛选、局部内容替换、高频快捷键动作禁止播放完整独立页转场。',
      interaction: '普通路由用 MaterialPageRoute + 全局 transition；返回保持前景右退、底层从左归位。',
      layout: '位移使用相对视口 0.16W，不写死像素；转场期间背景必须连续覆盖，禁止露出 Navigator 黑底。',
      motion: 'push 260ms shared-axis + fade；pop 约 300ms 非严格镜像；前后页面不能同时接近全透明。',
      adaptive: 'reduced-motion 移除长位移并保留短 crossfade/终态；不同刷新率仍按时间曲线连续。',
    ),
    '同路由内容替换': ShowcaseUsageStandard(
      useWhen: '外层页面、标题和导航不变，只替换右侧详情或同一内容槽时使用。',
      avoidWhen: '真正的新路由、Dialog 或需要空间来源关系的页面不要用简单 AnimatedSwitcher 代替。',
      interaction: '用户可连续切换，状态从当前值重新定向，不等待旧动画结束。',
      layout: '只替换内容子树；标题、导航、surface 和窗口框架保持原位。',
      motion: '约 220ms fade-through，避免同时重度双曝光；减少动态时即时替换。',
      adaptive: '横屏主从 detail 与顶级内容槽复用同一 AppContentPageSwitcher。',
    ),
    '列表淡入上移': ShowcaseUsageStandard(
      useWhen: '低频展示、首次说明或规范样板的少量重点列表项进入时使用。',
      avoidWhen: '日常滚动列表、数据表和用户高频访问页面禁止每次重播 stagger。',
      interaction: '进入后立即可交互，不因 stagger 锁定输入；只播放一次。',
      layout: '最多首屏 4 项，不改变最终列表几何。',
      motion: 'opacity 0→1 + Y 40→0，约 800ms；每项约 150ms 错开。',
      adaptive: '减少动态时直接显示终态；低性能设备不应产生大范围重绘。',
    ),
    '媒体淡入缩放': ShowcaseUsageStandard(
      useWhen: '单个低频重点媒体首次出现，需要轻微强调时使用。',
      avoidWhen: '普通缩略图网格、频繁刷新媒体和已经使用上移动效的元素不再叠加。',
      interaction: '动画期间不阻断点击、播放或辅助功能。',
      layout: '最终尺寸预先占位，禁止从 scale 0 导致布局跳变。',
      motion: 'opacity 0→1、scale .95→1，约 800ms ease-out；不与 40dp 上移叠加。',
      adaptive: '减少动态时直接 scale 1/opacity 1；大图需控制 raster 成本。',
    ),
    '局部状态与减少动态': ShowcaseUsageStandard(
      useWhen: 'hover、focus、pressed、展开、选择等局部状态变化使用短反馈。',
      avoidWhen: '禁止无语义循环、弹跳、长 delay 或用动画掩盖状态不清。',
      interaction: 'pointer-down 立即反馈；快速切换从当前状态继续，可中断。',
      layout: '状态层不改变控件几何、行高和相邻元素位置。',
      motion: '通常 80–200ms ease/短 ease-out；减少动态取消位移、缩放、parallax 和 stagger。',
      adaptive: 'hover 仅精确指针启用；触屏、键盘 focus 和无障碍状态保持等价。',
    ),
    '当前运行平台': ShowcaseUsageStandard(
      useWhen: '诊断 viewport、DPR、目标平台与减少动态状态时展示运行环境信息。',
      avoidWhen: '业务流程不能依赖该诊断 UI 才能正常工作，也不要把平台名当功能分支的唯一依据。',
      interaction: '只读诊断，不提供误导性的可编辑状态。',
      layout: '信息使用紧凑 Chip/文本流，随宽度换行。',
      motion: '环境值变化直接更新或短状态过渡，不使用强调动画。',
      adaptive: 'DPR/尺寸使用 MediaQuery 实际值；平台差异只处理真实 OS 能力边界。',
    ),
    'Windows 桌面规范': ShowcaseUsageStandard(
      useWhen: 'Windows 客户端需要窗口壳、命中区、键鼠、Acrylic 与字体回退规范时使用。',
      avoidWhen: '禁止在业务页面复制一套 Windows 标题栏、Esc 或右键实现。',
      interaction: '缩放边缘→系统按钮→Flutter 交互→拖动区；Esc 一次消费一层且不退出应用。',
      layout:
          '统一 AppWindowsShell/WindowChrome；Windows 无 WS_CAPTION，正文从 y=0 铺底，透明标题栏 overlay 且不加底部分割线。',
      motion: '窗口系统行为优先 OS 原生反馈；Flutter 局部动效遵循统一 reduced-motion。',
      adaptive: 'DPI、窗口大小、远程桌面和高对比度变化后重新应用能力状态。',
    ),
    'Windows 尺寸令牌': ShowcaseUsageStandard(
      useWhen: '窗口壳、标题栏、caption 按钮和默认/最小窗口尺寸需要共享常量时使用。',
      avoidWhen: '业务页面禁止复制这些数字形成第二套尺寸来源。',
      interaction: '尺寸令牌只定义几何，不自行处理点击；命中逻辑统一由窗口壳消费。',
      layout: '默认窗口 1301×855dp，小屏按可用工作区逐轴 clamp。',
      motion: '窗口尺寸变化由系统 resize 驱动，不对 width/height 再套 Flutter tween。',
      adaptive: '全部按 logical dp + DPI 感知换算，禁止按某个截图像素硬编码。',
    ),
    'Android 移动规范': ShowcaseUsageStandard(
      useWhen: 'Android 页面处理 edge-to-edge、安全区、高刷和 Release 验收时使用。',
      avoidWhen: '禁止用整体上移伪造状态栏适配，也不能把 debug 性能当交付结论。',
      interaction: '系统返回、触摸、长按和手势遵循共享业务模型。',
      layout: '背景可铺到系统栏后方，交互内容留在 SafeArea；底栏截止在导航栏上方。',
      motion: '请求设备支持的实际刷新率；不把 Surface 固定 60Hz，reduced-motion 同样生效。',
      adaptive: '至少覆盖 60Hz 与一个 90/120Hz 模式；发布使用 split ABI/混淆/符号分离。',
    ),
    'Flutter / Rust 分层': ShowcaseUsageStandard(
      useWhen: '跨端项目划分 UI 层和可复用确定性逻辑时使用。',
      avoidWhen: '禁止把协议、解析、存储和算法散落到页面 Widget，也不要让 Rust 负责 Flutter 视觉状态。',
      interaction: 'Flutter 只接线输入/状态；业务调用通过稳定 shared-core 接口。',
      layout: '页面、共享 Widget 与 bridge 分目录管理，避免单文件膨胀。',
      motion: '所有 UI 动效留在 Flutter compositor-friendly 层，Rust 不逐帧驱动视觉属性。',
      adaptive: 'Windows/Android 共享 Rust core 与 Flutter 状态模型，仅平台壳处理真实 OS 差异。',
    ),
    '规范覆盖总览': ShowcaseUsageStandard(
      useWhen: '需要检查规范是否有对应实时样板、演示或平台说明时使用索引。',
      avoidWhen: '禁止把索引当第二套业务导航或用它替代具体组件的使用标准。',
      interaction: '展开分组只用于查阅；规则位置文本应能指向对应样板类别。',
      layout: '位于单页规范末尾，使用 ExpansionTile + ListTile，避免额外页面跳转。',
      motion: '展开/收起使用短 Material 动画；减少动态时快速收敛。',
      adaptive: '窄屏允许规则位置换行；键盘和屏幕阅读器可逐组展开。',
    ),
  };

  static ShowcaseUsageStandard resolve(String title) {
    return _byTitle[title] ?? _fallback;
  }

  static bool hasExplicit(String title) => _byTitle.containsKey(title);
}

class ShowcaseSection extends StatelessWidget {
  const ShowcaseSection({
    super.key,
    required this.title,
    this.description,
    this.standard,
    required this.child,
  });

  final String title;
  final String? description;
  final ShowcaseUsageStandard? standard;
  final Widget child;

  ShowcaseUsageStandard get resolvedStandard =>
      standard ?? ShowcaseUsageStandard.resolve(title);

  @override
  Widget build(BuildContext context) {
    final standardsEnabled = ShowcaseStandardScope.isEnabled(context);
    assert(
      !standardsEnabled ||
          standard != null ||
          ShowcaseUsageStandard.hasExplicit(title),
      'ShowcaseSection "$title" 必须定义明确的使用标准。',
    );
    final showStandard = standardsEnabled || standard != null;
    final theme = Theme.of(context);
    final resolved = resolvedStandard;
    return Padding(
      padding: const EdgeInsets.only(bottom: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(
              description!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (showStandard) ...[
            const SizedBox(height: 14),
            _UsageStandardView(title: title, standard: resolved),
            const SizedBox(height: 18),
          ] else
            const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _UsageStandardView extends StatelessWidget {
  const _UsageStandardView({required this.title, required this.standard});

  final String title;
  final ShowcaseUsageStandard standard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = [
      ('适用', standard.useWhen),
      ('禁止', standard.avoidWhen),
      ('交互', standard.interaction),
      ('尺寸 / 布局', standard.layout),
      ('动效', standard.motion),
      ('响应式 / 无障碍', standard.adaptive),
    ];
    return Semantics(
      container: true,
      label: '$title 使用标准',
      child: Container(
        key: ValueKey('showcase-standard-$title'),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: theme.colorScheme.primary, width: 3),
          ),
        ),
        padding: const EdgeInsets.only(left: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 900;
            final itemWidth = twoColumns
                ? (constraints.maxWidth - 24) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                for (final entry in entries)
                  SizedBox(
                    width: itemWidth,
                    child: _UsageStandardRow(label: entry.$1, body: entry.$2),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _UsageStandardRow extends StatelessWidget {
  const _UsageStandardRow({required this.label, required this.body});

  final String label;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class ResponsiveWrap extends StatelessWidget {
  const ResponsiveWrap({
    super.key,
    required this.children,
    this.minItemWidth = 260,
  });
  final List<Widget> children;
  final double minItemWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / minItemWidth).floor().clamp(
          1,
          4,
        );
        final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

# 导航与布局动效

> 规则类型：**持续适用**。独立页面转场、同页内容替换、侧边栏运动或主从方向切换发生变化时加载本分区。

## 独立页面
- 只有真正拥有独立 Back/Pop 层级的页面才使用独立页面动效。普通独立页面使用共享 `AppIndependentPageTransitionsBuilder`；只有需要真实几何连续性的场景才使用 `AppIndependentPageRoute`。
- 同一页面 shell 内的顶层导航 destination、Tab、分类、设置分区、宽屏主从详情替换等不是独立路由，不应用整页平移动效；使用共享 `AppContentPageSwitcher` 或在 reduced-motion 下直接替换。
- `AppIndependentPageTransitionsBuilder` / `AppIndependentPageRoute` 已由 FlutterDesign package 维护 push/pop 的位移、透明度、surface underlay、像素对齐、正反向关系和 reduced-motion。业务页面不得复制其时长、曲线、比例或关键帧。
- 页面转场必须始终有与主题匹配且不透明的 route surface；中间帧不得露出 Navigator/window/engine 黑底或透明底。
- 标准 Material route 应使用真实 `secondaryAnimation` 驱动出场/底层页面；自定义 route 必须提供等价的 outgoing motion，不能只动画前景。

## 侧边栏与内容切换
- `AppSidebarLayout` / `AppSidebarMasterDetailLayout` 已维护展开/收起、侧栏与内容关系以及 reduced-motion。业务页面直接使用 package 公共 API；技能文本不列出构造参数，也不在调用点重写内部时长、视差、宽度或曲线。
- 宽屏主从详情切换、NavigationRail/侧栏顶层页面切换统一使用 `AppContentPageSwitcher`；不要创建第二套 interval/curve/switcher。只有被替换的内容区域变化，master pane、外层 detail surface、导航和窗口 chrome 保持稳定。
- 高频键盘命令触发的页面/面板可以按 `motion-core.md` 缩短或取消完整页面动效，不强制为重复键盘导航播放整套转场。
- 移动端（非桌面导航）底栏与侧边栏换位由 `AppAdaptiveNavigationBar` 维护：底栏保留自身布局，让出底部预留空间并绕共用左下角旋转摆到侧边栏位置，侧边栏同时由 clip 揭示；一个页面树、一个导航 controller 全程不换。业务只切换 presentation，不得为横竖屏各挂一套导航或业务树，也不得复制旋转角度、时长或曲线。
- 桌面导航高亮是一块受限的直接操作面：按下后以短时轻微放大给出抓住反馈，1:1 跟随指针；越过目的地中心时立即通过同一 controller 切换页面；释放后从当前位移和速度继续，以阻尼弹簧收敛到最近目的地，且渲染位置永不超过首个和最后一个导航项。滚轮事件按同一阈值逐项切换，不与拖动并行抢状态。所有这些参数由 package 统一维护。
- 一级分类栏的点击、滚轮和受控换页由 Material `TabBar` 原生 indicator 绘制，精确沿用 PiliPlus 所依赖的 `TabIndicatorAnimation.elastic`：`TabController` 300ms、`Curves.ease`，左右边缘分别以加速/减速正弦插值收敛。鼠标在选中标签文本或下划线上开始拖动后进入临时直接拖动，触摸长按成立后进入；临时下划线按真实标签宽度连续插值，拖动开始时立即放大，越过分类中心即以同一 `onSelected` 回调切换内容，释放后限制在分类栏内并交回原生 indicator。

## 主从方向变化
- 方向/断点变化使用 `pages-layout.md` 定义的真实 pane 语义与显式选择状态。只有存在真实显式详情选择时，宽→窄才进入独立详情；窄→宽先恢复底层主从，再把当前详情收敛回新的 detail pane。
- 保留详情 State、`ScrollController`、焦点和未保存输入。不要为宽/窄分别挂载两套业务树，也不要让 breakpoint 抖动重复 push/pop。
- 标准路由型主从的 compact 主列表 → 独立详情，以及 compact/wide 详情几何迁移，直接使用 package 的 `AppMasterDetailPageRoute`。详情 surface 必须属于移动中的动画子树，因此背景在位移过程中同步渐显/渐隐；业务页面不得复制 route transition。技能只描述“何时使用”和状态连续性，不重复内部像素、比例、时长、曲线或 opacity 参数。

## 局部布局动效
- 只有独立、可点击、低频卡片允许轻微 hover lift/shadow；列表、菜单、按钮、设置行和导航项用状态层，不用 hover 飘动。
- hover/focus/pressed/expand/select 使用短、克制、可中断的状态动效，不加入无语义循环、弹跳或人为延迟。

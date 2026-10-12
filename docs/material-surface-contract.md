# Material 层级色与 Windows 亚克力契约

## 配色来源

对齐 Kotlin / Android Material 3 的系统色源与语义角色：Android 支持动态色时使用系统调色板，Windows 使用系统强调色生成亮/暗 Material 调色板；无动态色时使用应用种子色生成 Material 3 回退。`AppTheme` 接收完整 ColorScheme，不把平台调色板重新简化为一个 primary 色。

官方 `dynamic_color` 1.9.0 修复了旧版缺失 surface 角色的问题。本工程使用 Flutter 内置 Material 类型，因此依赖兼容这套类型的 1.9 系列；2.x 使用独立 material_ui 类型，不能直接混入现有 Material 控件树。颜色遵循平台与主题设置，不声称不同系统版本的 Kotlin 与 Flutter 逐像素相同。

## 层级与材质范围

ColorScheme、默认 Scaffold/canvas、卡片、输入框、按钮、导航选中指示器、菜单、弹窗、侧页与侧边内容保持不透明。卡片使用 surfaceContainerLow，输入填充使用 surfaceContainerHighest，弹窗与菜单使用 surfaceContainerHigh，导航选中和 FAB 使用 secondaryContainer/onSecondaryContainer。

首页及独立页面 Navigator 的动画 underlay 在原生材质激活时始终透明，共用 WindowChrome 的唯一根背景。原先独立路由在260ms转场结束后才去掉opaque underlay，制造了每次进入页面都在加载材质的观感；路由切换不重建根材质、不重新调用原生启用或读取壁纸。内容卡片、按钮、弹窗与侧页内容自己的Material表面保持不透明。

Windows 原生客户区材质参考 flutter_acrylic 的 SetWindowCompositionAttribute Acrylic blur-behind 实现：先清除 DWM 系统背景刷，再启用 ACCENT_ENABLE_ACRYLICBLURBEHIND，避免两套刷子叠加成实色。保留默认 Flutter 渲染器，未固化无改善的 Skia 对照设置。

窗口顶栏是透明覆盖，不单独绘制层级背景。桌面导航栏保留 Material navigationSurface 层级色，其背景从窗口 y=0 延伸到底部；标准设置页横屏的各 pane 背景也延伸到顶栏，顶栏自然继承其下方的背景。只有导航文字、按钮与 pane header 在内部消费 32dp 顶部安全区，不能给整个导航或 pane 增加顶部占位。

Windows 原生 backdrop 成功后，只有根窗口背景 micaSurface（alpha .42）和导航材质 navigationSurface（alpha .72）使用透明度。NavigationBar、NavigationRail、应用主导航和分类导航遵循主题；Windows 自绘顶栏始终透明且不绘制可见标题或图标，内容侧栏不使用这些透明 token。`AppSidebarLayout` 与 `AppSidebarMasterDetailLayout` 属于上下文内容面：其侧栏默认 `surfaceContainerLow`、详情内容默认 `surface`，两种状态都保持不透明，不读取亚克力可见性，只有调用方显式传入 `sidebarColor` / `contentColor` / `detailColor` 才覆盖。`AppAdaptiveMasterDetailLayout` 的 secondary detail（从属/侧页内容）同样属于内容面：默认 `surfaceContainerLow` 且保持不透明，不读取亚克力可见性，只有显式 `detailColor` 才覆盖；其 primary master pane 保留窗口根/导航材质语义，`masterColor` 覆盖优先。系统 backdrop 不可用时这些面同样保持不透明。液态玻璃控件属于导航栏，它的 blur 只裁剪到栏区域，内部选中指示器不透明；弹窗只用普通 Material 表面与遮罩。

全局反馈层 `AppToastScope` / `AppToastHost` 不参与材质层级：toast 绘制在 `colorScheme.inverseSurface` 上并始终保持不透明；scope 位于 Navigator 之上，让所有 route 共用同一个反馈控制器，host 位于 shell 之内以继承自绘顶栏的安全区。

`showAppMaterialDialog` 在桌面端有独立呈现：遮罩不使用标准 scrim，而是 `BackdropFilter` 模糊（最大 sigma 18）；对话框贴顶，最小宽 560、最大宽 720、底部圆角 28，仍是普通不透明 Material 表面。移动端保持标准 scrim 与居中缩放。

桌面弹窗是自绘顶栏安全区的唯一例外：`showAppMaterialDialog` 的路由表面从窗口 `y=0` 开始并覆盖透明 caption，弹窗内部再消费安全区；`showAppMoreWaysToOpenDialog`、`showAppFilePickerDialog` 等自有模态不得在 route 外再套一层居中 `Dialog` 或 `insetPadding`。桌面 `AppMaterialDialogRoute` 必须关闭 `DialogRoute` 自带的 `useSafeArea`，否则 route 会再次把整个弹窗表面下移 32dp；顶部安全区只由弹窗内容内部消费一次。

## FlutterDesign 新工程如何落实

1. 从 `templates/initialized_blank_flutter` 或它的 ZIP 物化空白工程。
2. Windows 原生能力不再靠复制进工程的 runner 源码，而是由 `flutter_design_windows` 插件提供：`flutter_design` 的 `pubspec.yaml` 以 path 依赖声明 `plugin/flutter_design_windows`，客户区 Acrylic、caption host 与 frame 规则经 Flutter 插件图自动注册；标准模板内置同一插件与相对 path 依赖，工程随依赖更新自动前进。模板仍提供 AppTheme、App/平台动态色接线与 Windows shell；home 根 Scaffold 明确使用根背景 token，其他 Scaffold 默认不透明。发布归档只排除仓库根 `windows/**`（stock host、随 SDK 缓存），嵌套 `plugin/flutter_design_windows/windows/**` 仍随包发布。
3. 新工程独立设置名称、包身份和 Android Release 签名；模板不含有效完成 receipt 或私钥。
4. 初始化实际执行格式化、分析、测试、Windows 构建、Android Release 构建和桥接源代码验证，通过后才写本工程 receipt。
5. `standard_template_manifest.json` 控制标准文件更新，`.flutter-app-design-template-ownership.json` 记录每个受管文件的 `owned`/`fork` 状态。更新器按内容基线（不使用哈希）比较上一版模板、当前工程与新上游：未改动的受管文件自动前进，被自定义或被本地删除的文件保留为 fork 而不从清单移除，自定义依赖版本保持不动；文件内容与当前上游一致时重新变为 owned。更新不覆盖业务 App、页面、窗口产品身份或签名，改动后重新验证。

这是 FlutterDesign 技能与模板的自动接线及验证流程，普通 `flutter create` 只建立 Flutter 骨架，不会自动带入这些契约。当前本机安装的 Flutter App Design 技能同步到这套模板后，后续按该技能创建工程即可沿用。

## 参考

- https://pub.dev/packages/dynamic_color/changelog
- https://github.com/material-foundation/flutter-packages/tree/main/packages/dynamic_color
- https://developer.android.com/develop/ui/compose/designsystems/material3#dynamic_color

组件展示与推入路由的背景始终从窗口 y=0 绘制，WindowChrome 不裁剪顶部绘制，也不下移 Navigator。透明 caption overlay 继承当前导航或页面背景；AppBar、AppPageHeader、AppMasterDetailPaneHeader 负责让文字和按钮避开顶部安全区。禁止独立标题栏色带、顶部占位与分割线。

## 亚克力切换渐变

`AppWindowsBackdropController` 同时管理原生生命周期和 240ms 共享渐变。开启先确认原生材质，再逐渐降低背景覆盖；关闭先使背景完全不透明，再关闭原生刷子。快速反向切换从当前进度继续；原生关闭请求尚未完成时保持不透明，重新启用确认后再渐显。原生拒绝/合成不可用时恢复不透明，减少动效时立即达到同一最终状态。`AppAcrylicMaterial` 只通知读取材质的绘制层，页面状态与普通内容不会整体淡出；透明度插值保留 Material 底色的色相。展示 App 和空白模板仅接入该公共控制器。

## 标准页面头与设置详情圆角

所有组件测试页的公共标题入口消费 `AppPageHeader`，独立详情页也使用同一组件；标题区继承当前页面背景，不使用导航层级色，不单独增加 elevation/surfaceTint。Scaffold 的 FAB 和底栏槽位保持真实可交互。横屏设置的右侧详情为不透明 `surfaceContainerLow`，左侧保留24dp上下圆角；圆角外由共享根背景覆盖，页面仍从窗口y=0开始绘制，标题仅在内部避开caption安全区。

# 基础问题排查

> 规则类型：**持续适用**。当 Flutter 桌面/移动应用出现反复发生的渲染、材质、模板或平台集成问题，而不是某个单独 Widget 的局部 bug 时加载本分区。

## 何时加载
- Windows Acrylic/Mica/backdrop 不出现、闪烁、溢出窗口边界或让 surface 难以阅读。
- Windows 标题栏/顶栏出现旧非客户区边框、双标题栏、命中区域错误，或内容不再正确延伸到自绘顶栏后方。
- 桌面文字显示异常、CJK glyph fallback 不一致、标题 glyph 不正确，或 DPI/显示缩放变化破坏最小尺寸和命中区。
- Material 3 surface/container 层级倒置、过平，或仍使用旧 `surfaceVariant` / 截图颜色而不是 `ColorScheme` 语义角色。
- 标准模板需要向由 `initialized_blank_flutter` 创建的项目传播更新，同时不能触碰项目身份、签名、回执或业务代码。

## 官方与参考资料
- Flutter Material 3 主要通过 `ThemeData.colorScheme` 和 `ThemeData.textTheme` 控制；Material 3 自 Flutter 3.16 起默认启用：https://docs.flutter.dev/release/breaking-changes/material-3-default
- Material 3 新颜色角色包括基于 tone 的 `surfaceContainer*`：https://docs.flutter.dev/release/breaking-changes/new-color-scheme-roles
- Flutter `ColorScheme` API：https://api.flutter.dev/flutter/material/ColorScheme-class.html
- Flutter `Material.surfaceTintColor` 文档：https://api.flutter.dev/flutter/material/Material/surfaceTintColor.html
- Flutter Windows 官方文档：https://docs.flutter.dev/platform-integration/windows/building
- `flutter_acrylic`、`dwm`、`bitsdojo_window` 可作为 Windows backdrop/DWM/custom frame 的实现参考，但项目最终行为以 FlutterDesign 自身 shell/theme 契约为准。

## Canonical 文件与职责
| 问题 | Canonical 文件 | 必须保持的行为 |
| --- | --- | --- |
| Acrylic/Mica 材质 | `lib/src/app.dart`、`lib/src/theme/app_theme.dart`、`lib/src/shared/platform/app_windows_backdrop_platform.dart`、`plugin/flutter_design_windows/windows/window_chrome_host.cpp` | 原生 backdrop 先确认成功；不支持、高对比度、远程或 composition 不可用时回到不透明 surface；应用 surface 统一读取 `AppMaterialSurfaceTokens` / `AppSurfaceHierarchy`。 |
| 桌面文字 | `lib/src/theme/app_theme.dart`、`lib/src/shared/window_chrome.dart` | Windows 普通文本只把 `Microsoft YaHei` 用作中文缺字 fallback；caption glyph 使用适合的系统图标字体。不要通过改字号、字重或布局掩盖字体问题。 |
| 全局文字大小 | `lib/src/shared/widgets/app_text_scale.dart`、`lib/src/shared/widgets/app_text_scale_setting.dart`、`lib/src/shared/platform/app_text_scale_preferences.dart` | 使用公共根部文字作用域、标准设置项和偏好 adapter。紧凑控件与默认排版分开；系统文字缩放保留一次，应用偏好另存，滑动预览不写盘，释放后保存。 |
| Web UA 自适应 | `lib/src/shared/platform/app_platform_profile.dart`、`lib/src/shared/widgets/adaptive_navigation_bar.dart`、`lib/src/theme/app_theme.dart` | Web 只按浏览器 UA 判设备类别：电脑 UA 走桌面导航与桌面密度；手机/平板 UA 走移动导航与标准触控密度；所有调用点复用同一 profile。 |
| 桌面 DPI | `plugin/flutter_design_windows/windows/window_chrome_host.cpp`、`plugin/flutter_design_windows/windows/windows_shell_contract.h`、`lib/src/shared/window_chrome.dart`、`lib/src/theme/app_page_transitions.dart` | 使用 Flutter/Win32 DPI helper、处理 `WM_DPICHANGED` 推荐 rect、需要时做 pixel snap；页面不自行补任意 scale factor。 |
| Material 层级色 | `lib/src/theme/app_theme.dart`、共享布局/导航 package 组件、页面 theme usage | 使用 `surface`、`surfaceContainerLow`、`surfaceContainer`、`surfaceContainerHigh` 和统一 ThemeExtension；页面不硬编码截图色。 |
| 顶栏/标题栏 | `lib/src/shared/windows_app_shell.dart`、`lib/src/shared/window_chrome.dart`、`plugin/flutter_design_windows/windows/window_chrome_host.cpp` | 自绘标题栏作为透明 overlay；原生 caption/non-client painting 被抑制；native hit-test 保留；页面背景从窗口顶部绘制。 |
| 标准模板传播 | `skill-package/flutter-app-design/standard_template_manifest.json`、`tools/update_standard_template.ps1`、模板 metadata | 只复制 manifest 明确列出的标准文件；永不复制 signing material、receipt、项目身份、业务页面、build cache 或 `.dart_tool`。 |

## 排查流程
1. 先确认项目有有效的 `.flutter-app-design-init.json`，再判断问题属于 Windows shell、theme、controls、页面还是模板传播。
2. 创建新 wrapper 或页面补丁前先检查 canonical 文件和 FlutterDesign package 公共组件；已经由 package 解决的问题直接修 package，不在业务页重复实现。
3. Acrylic/Mica：先确认原生能力和结果，再检查 Flutter 材质层；原生 backdrop 失败时不得继续强制透明 surface。
4. 文字：先检查主题 fallback，不把 CJK 字体设成全局 `fontFamily`。
5. Web UA：先确认 AppPlatformProfile 的 UA 分类；电脑 UA 必须同时命中桌面导航和桌面密度，手机/平板 UA 必须同时保持移动端语义。不要用 viewport 宽度或 Flutter TargetPlatform 替代 UA 契约。
6. DPI 与文字大小：分别检查 native logical/physical 转换、推荐 rect、Flutter pixel snap、桌面默认排版、应用全局文字偏好和系统 `TextScaler`。Windows 官方引擎已监听系统“文字大小”；复用其 `MediaQuery` 更新，不再通过插件重复读取并乘一次。公共 `AppTextScale` 在根部合成应用偏好，验证本地化后的字号、中文缺字 fallback、非线性系统缩放及大字号布局；页面不添加任意 scale factor 纠偏。
7. Material 颜色：把页面颜色映射到 `ColorScheme` surface/container 和 ThemeExtension；截图复制色应替换为语义角色。
8. 标题栏：先验证原生 caption/non-client suppression 和 hit-test，再改 Flutter layout。
9. 模板传播：先以 WhatIf/dry-run 方式运行标准模板更新器，确认只命中 manifest 管理且与旧模板基线一致的 owned 文件，再执行传播；自定义文件、删除项和依赖版本覆盖保持 fork。新模板带独立 ownership 记录，旧工程从记录的 Release 或明确提供的旧模板来源建立内容基线；缺少来源时不得覆盖文件。初始化 receipt 不充当内容基线。
10. package 组件问题：技能不复制其内部参数。需要修正几何、动效、默认值或 platform contract 时，修改组件源码/adapter 和测试，业务调用点保持薄。

## 验证
- `flutter analyze`、相关 Flutter tests、Windows native contract tests。
- 涉及模板时验证 manifest、模板 metadata、归档内容与标准源文件一致。
- 涉及材质/DPI/标题栏时做真实 Windows Release/高 DPI smoke，而不是只看 Debug 单一显示比例。

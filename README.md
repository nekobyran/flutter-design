# Luma UI Lab

面向 Windows 与 Android 的 Flutter Material 3 UI 展示模板。项目使用同一套页面、状态和回调，在桌面显示 `NavigationRail` 与设置主从布局，在移动端显示 `NavigationBar` 与独立详情路由。

## 页面

- **概览**：品牌 Hero、设计原则与状态摘要
- **规范展示**：控件、动作菜单、多选栏、分类/筛选/页面标签、主从布局、动效、平台能力与 47 条规范索引
- **主题实验室**：基于种子色实时生成 `ColorScheme`
- **设置**：桌面主从布局与移动端独立详情页面

## 设计特性

- Material 3 与语义化 `ColorScheme`
- 840dp 自适应导航断点
- Windows 32dp 透明自绘顶栏 overlay：窗口样式移除 `WS_CAPTION`，页面/侧栏/主从背景从 y=0 延伸到窗口顶部，同时保留原生缩放、拖动、Snap、系统菜单与标题按钮命中区
- 亮色、暗色和跟随系统主题
- 响应系统 `disableAnimations` 的 reduced-motion 行为
- 140ms 独立页面覆盖式转场：新页始终不透明，仅旧页左移渐隐
- 官方 Material `AlertDialog` 改进样板：0.90→1.00 中心放大淡入、滚动内容、IME 提交、内联校验失败不关闭
- 桌面右键/Menu/Shift+F10 与移动长按共享动作菜单；桌面菜单与移动 64dp 多选栏自适应
- 触控、键鼠、Tooltip 与 Semantics 基础支持
- 普通列表使用留白、分隔和状态层；卡片只用于独立强调内容

弹窗行为、列表 alpha + Y 位移动效以及选择动作优先级参考了开源项目 [MaterialFiles](https://github.com/zhanghai/MaterialFiles) 的 Material 组件使用方式；实现使用 Flutter 官方 Material 组件独立完成。

## 运行

```powershell
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Analyze
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Test
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildAllDebug
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildWindowsRelease
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildAndroidReleaseSlim
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action RunWindowsDebug
```

也可以直接使用 `command/flutter-client-*.cmd` 包装脚本。

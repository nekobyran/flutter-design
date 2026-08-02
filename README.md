# Luma UI Lab

面向 Windows 与 Android 的 Flutter Material 3 UI 展示模板。项目使用同一套页面、状态和回调，在桌面显示 `NavigationRail` 与设置主从布局，在移动端显示 `NavigationBar` 与独立详情路由。

## 页面

- **概览**：品牌 Hero、设计原则与状态摘要
- **组件**：按钮、选择器、反馈、Dialog、输入框等交互范例
- **主题实验室**：基于种子色实时生成 `ColorScheme`
- **设置**：桌面主从布局与移动端独立详情页面

## 设计特性

- Material 3 与语义化 `ColorScheme`
- 840dp 自适应导航断点
- Windows 32dp 自绘顶栏，保留原生缩放、拖动、Snap、系统菜单与标题按钮命中区
- 亮色、暗色和跟随系统主题
- 响应系统 `disableAnimations` 的 reduced-motion 行为
- 触控、键鼠、Tooltip 与 Semantics 基础支持
- 普通列表使用留白、分隔和状态层；卡片只用于独立强调内容

## 运行

```powershell
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Analyze
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action Test
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action BuildAllDebug
pwsh -NoProfile -File command/Invoke-FlutterClient.ps1 -Action RunWindowsDebug
```

也可以直接使用 `command/flutter-client-*.cmd` 包装脚本。

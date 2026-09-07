# 入口索引

- 应用入口：`lib/main.dart`
- 根应用与主题状态：`lib/src/app.dart`
- 自适应应用外壳：`lib/src/app_shell.dart`
- 顶层页面：`lib/src/pages/catalog/`、`pages/`、`animation/`、`rules/`；设置模板与详情页位于 `lib/src/pages/settings/`
- 共享组件：`lib/src/shared/widgets/`
- Material 3 主题：`lib/src/theme/app_theme.dart`
- Windows 自绘顶栏：`lib/src/shared/window_chrome.dart`
- 桌面 UI token：`lib/src/theme/app_ui_tokens.dart`
- Win32 命中测试与窗口框架：`windows/runner/win32_window.cpp`
- 统一命令：`command/Invoke-FlutterClient.ps1`

Windows 与 Android 共用 Flutter Widget Tree，仅由布局宽度切换导航与主从呈现。

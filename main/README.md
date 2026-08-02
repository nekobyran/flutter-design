# 入口索引

- 应用入口：`lib/main.dart`
- 根应用与主题状态：`lib/src/app.dart`
- 自适应应用外壳：`lib/src/app_shell.dart`
- 页面：`lib/src/pages/overview/`、`components/`、`theme_lab/`、`settings/`
- 共享组件：`lib/src/shared/widgets/`
- Material 3 主题：`lib/src/theme/app_theme.dart`
- 统一命令：`command/Invoke-FlutterClient.ps1`

Windows 与 Android 共用 Flutter Widget Tree，仅由布局宽度切换导航与主从呈现。

# Mobile

> Rule class: **ongoing**. One-time Android platform, edge-to-edge, high-refresh, and signing scaffolding is owned by `initialization.md`.

- 状态栏使用 edge-to-edge：页面/卡片/surface 背景铺到系统状态栏，标题、按钮、列表首项等交互内容仍放在顶部 `SafeArea` 内并保持既定边距；背景层与内容层分离实现，禁止用整体上移伪造。底部内容和各类栏必须由 `SafeArea(bottom:true)` 截止在系统导航栏上方，不向其后延伸。
- **Android Debug 打包禁令：**Android 调试仅允许交互式 `flutter run`/IDE 调试；禁止主动执行任何 Debug APK/AAB 打包任务，包括 `flutter build apk --debug`、`flutter build appbundle --debug`、Gradle `assembleDebug`/`bundleDebug` 或等价任务，也不得保留或发布这类 Debug 包作为构建/交付产物。Android 可分发构建只允许 Release；移动端交付必须执行 Release 极致压缩构建，优先运行项目 `BuildAndroidReleaseSlim`，缺失时补齐等价脚本，启用代码/资源收缩、混淆、ABI 拆分与符号分离，记录 APK/AAB 的路径、逐文件大小、版本/构建号与 ABI，并完成 Release 安装、启动烟测。
- **Android Release 签名持续契约：**项目身份/Release key 的创建、恢复、证书记录与历史签名迁移只由 `initialization.md` 执行。初始化完成后，`buildTypes.release` 只能引用该工程既定的专用 `signingConfigs.release`，禁止使用或回退到 `signingConfigs.debug`；缺失或证书不一致必须直接失败，不得因清理、换 SDK、换用户目录或重建环境自动生成替代 key。签名私钥和凭据不得提交 Git，应从该工程的安全备份恢复到固定路径；后续所有 Release 必须沿用同一 key。
- Android 请求设备支持的 90/120Hz 等高刷，不得被 Activity/Surface/平台视图固定为 60Hz；随窗口、前后台和显示器变化重选，Flutter 使用实际 refreshRate/vsync。仅能力、省电或温控可降级；测试覆盖 60Hz 与至少一个 90/120Hz 模式。
- **文件“更多方式打开”：**应用自用候选列表必须以 `ACTION_VIEW + data/mime` 经 `PackageManager.queryIntentActivities(...MATCH_DEFAULT_ONLY)` 查询真实 Activity，并在 Android 11+ 的 `<queries>` 声明同语义 `VIEW` intent 可见性；本地路径先通过应用私有 `FileProvider` 转为 `content://`，已有 `content://` 保持原 URI，并用 `FLAG_GRANT_READ_URI_PERMISSION` 授予所选目标。Flutter `Directory.systemTemp` 在 Android 可能落到 `codeCacheDir`，若该文件不在 FileProvider 已声明根目录内，平台 adapter 必须先复制到应用私有 `cacheDir/open_with/` 再生成 URI，禁止扩大 provider 根目录来绕过边界。列表项 `id` 使用显式 `ComponentName`，点击后对同一 `VIEW` intent 设置该 component 启动；禁止用系统 `ACTION_CHOOSER` 代替应用自用列表，也禁止暴露 `file://` URI。

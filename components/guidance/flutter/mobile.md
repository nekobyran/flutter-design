# 移动端

> 规则类型：**持续适用**。Android 平台、edge-to-edge、高刷新率和签名等一次性结构配置由 `initialization.md` 负责。

- **Edge-to-edge：**页面/卡片/surface 背景铺到系统状态栏后方，标题、按钮、列表首项等交互内容仍位于顶部 `SafeArea` 内并保持既定间距；背景层与内容层分离，禁止用整体上移伪造。底部内容和各类栏由 `SafeArea(bottom: true)` 截止在系统导航栏上方。
- **Android Debug 打包禁令：**Android 调试只允许交互式 `flutter run`/IDE 调试；禁止主动执行 Debug APK/AAB 打包任务，也不得保留或发布 Debug 包。可分发构建只允许 Release；交付时执行项目 Release 压缩构建链，启用代码/资源收缩、混淆、ABI 拆分与符号分离，并记录产物路径、大小、版本/构建号与 ABI，完成 Release 安装和启动烟测。
- **Android Release 签名持续契约：**项目身份/Release key 的创建、恢复、证书记录与历史签名迁移只由 `initialization.md` 执行。初始化完成后，Release 只能引用工程既定专用 signing config，不得回退 debug signing；缺失或证书不一致必须失败，不得因清理或换环境自动生成替代 key。签名私钥和凭据不提交 Git，后续 Release 始终沿用同一 key。
- **高刷新率：**请求设备实际支持的高刷新模式，不把 Activity/Surface/平台视图硬锁 60Hz；随窗口、前后台和显示器变化重新选择，Flutter 使用实际 refreshRate/vsync。只有设备能力、省电或温控允许降级；验证覆盖 60Hz 与至少一个可用的 90/120Hz 级模式。
- **应用外灵动岛消息：**业务层使用 `AppDynamicIslandMessage` + `AppDynamicIslandMessagePlatform`，不要在平台文档或业务页复制 package 内部几何、spring 或时序参数。Android 平台 adapter 只负责 `SYSTEM_ALERT_WINDOW` 授权和 `TYPE_APPLICATION_OVERLAY` 应用自有浮窗；未授权时显式打开 `Settings.ACTION_MANAGE_OVERLAY_PERMISSION`，不得静默失败或借 Accessibility/通知权限绕过。浮窗不抢输入焦点，实际 Window 命中范围只覆盖可见岛体；点击岛体可以回到宿主应用。
- **文件“更多方式打开”：**业务层使用 `AppMoreWaysToOpenButton` / `AppOpenWithPlatform`。Android adapter 以 `ACTION_VIEW + data/mime` 通过 `PackageManager.queryIntentActivities` 查询真实 Activity，并在 Android 11+ 声明匹配的 `<queries>` 可见性。本地路径经应用私有 `FileProvider` 转为 `content://`，必要时先复制到已声明的私有 cache root；禁止扩大 provider 根目录、暴露 `file://`、硬编码应用名单或调用系统 `ACTION_CHOOSER` 代替应用自有列表。handler id 使用明确 `ComponentName` 并保持对业务层不透明。

# 初始化

> 规则类型：**仅初始化**；除非某条规则明确标记为**条件/迁移**。  
> 初始化 schema：`1`。技能标记：`flutter-app-design@init-1`。当前模板标记：`initialized-blank-flutter@25`。

## 新项目强制规则

每个新建 Flutter 项目都必须完整读取本文件，并在功能开发前执行所有适用检查。预初始化模板只能覆盖可复用结构工作，不能跳过真实项目初始化。模板已提供的项目只需验证其结构，然后物化项目唯一身份与 Android Release 签名状态，全部通过后才能写入有效项目回执。

每次执行初始化、项目创建/引导或初始化负责的迁移前，使用执行时最新的 Flutter stable，并来自批准的非 C 盘 SDK 根目录。若当前 SDK 过旧或位于 beta/dev/master，先切换/升级到最新 stable；记录 `flutter --version` 与 `flutter channel` 作为初始化证据。

成功完成后写入 `.flutter-app-design-init.json`。后续常规任务只读取根 `SKILL.md`、这个小型回执以及实际需要的最小领域分区。回执有效且当前任务不涉及初始化负责文件时，不重新加载本文件。

以下任一情况成立时重新执行初始化：回执缺失/无效；`schemaVersion != 1`；`skillMarker` 不一致；请求平台不在 `platforms`；初始化负责的文件/检查缺失或发生实质变化；项目身份或签名状态无效；用户明确要求 bootstrap、migration 或 reinitialization。

## 项目回执契约

项目根目录中的 UTF-8 JSON 至少包含：

```json
{
  "schemaVersion": 1,
  "skillMarker": "flutter-app-design@init-1",
  "state": "complete",
  "platforms": ["windows", "android", "web"],
  "template": {"id": "initialized-blank-flutter", "version": 25},
  "completedChecks": [],
  "projectIdentityMaterialized": true,
  "androidReleaseSigningMaterialized": true,
  "verifiedAt": "RFC3339 timestamp"
}
```

`state` 必须为 `complete`；`completedChecks` 只能记录已验证项目。模板自身的 baseline 标记不能代替真实项目回执。

示例中的模板版本对应当前基线；执行时从 `standard_template_manifest.json` 与模板 `.flutter-app-design-template.json` 读取实际版本，不把文档示例当作完成回执，也不因示例固定值降级已有工程。

## 初始化检查表

### 1. Flutter 共享壳与架构
- 建立正常目录与职责边界：页面位于 `lib/pages/<page>/`，共享 UI 位于 `lib/shared/<capability>/`，平台/FFI/MethodChannel adapter 位于 `lib/shared/platform/`（或项目既有的 `lib/src/... ` 等价结构），主题/动效 token 位于 `lib/theme/`。Dart 页面和 Widget 只负责渲染、导航、动效、可访问性、输入接线与视图瞬时状态；确定性的协议/网络/解析/授权/业务校验/重试/存储/文件/进程/密码学/模型转换/算法逻辑放 Rust shared core；真正依赖 OS 的能力保持在窄 platform adapter。
- 接入 Material 3 主题、`ColorScheme`、不透明 route/surface 基线和共享独立页面转场，并关闭 debug banner。
- 接入共享 `AppEscapeDispatcher`；应用/窗口壳只接线一次。后续 Esc 行为由 `architecture-theme.md` 与 `desktop.md` 管理。
- 建立稳定自适应 shell，在横/竖屏、桌面/移动之间复用同一 Widget Tree、状态、目的地模型和回调。空白工程不要预加载所有可选展示控件。

### 2. Windows 结构初始化
- 使用公共 `AppWindowsShell`、`WindowChrome` 与共享主题；Windows 原生壳由 `flutter_design` 的传递依赖 `flutter_design_windows` 提供，`pub get` 通过官方插件图自动注册，runner 保持 stock Flutter 宿主。标题栏几何、caption 命中区、窗口尺寸、DPI、Snap、系统菜单、DWM 圆角及安全区以 package/plugin 源码和测试为唯一事实源，技能文本不复制内部参数。
- 当前标准模板内置同一 plugin 和相对 path 依赖；已有工程优先接入公共 package，模板工程仅由 manifest 更新器传播受管理文件并保持业务自定义为 fork。禁止复制旧内联 runner 桥；原生插件升级后完整重建 Windows，并验证 Dart/native 契约。业务页面不手写标题栏尺寸、caption 参数、resize border 或安全区常量。
- 保持所需 Windows 原生链接、caption MethodChannel 与共享壳契约一致，并验证普通/最大化窗口、DPI 变化和系统窗口交互。后续桌面行为由 `desktop.md` 管理。

### 3. Android 结构初始化
- 一次性建立 edge-to-edge：页面/surface 背景可以延伸到状态栏后方，但交互内容仍受 SafeArea 约束；底部交互内容必须停在系统导航 inset 上方。后续规则由 `mobile.md` 管理。
- 建立高刷新模式选择/请求逻辑，跟随活动 display/window，在设备支持时请求合适的高刷新模式，不把应用硬锁到 60Hz；生命周期/显示器变化时重新评估，允许电源、温控与设备能力降低结果。
- 建立 Release 构建强化与**仅 Release、失败即停止**的签名路径。项目 Release 身份尚未物化前，Debug/Profile 开发仍应可用。

### 4. Web 结构初始化
- Web 自适应设备类别只读取浏览器 User-Agent，并集中由 `lib/src/shared/platform/app_platform_profile.dart` 解析；禁止在导航、页面或主题中各自复制 UA 正则/字符串判断。
- 电脑 UA 必须使用桌面导航语义，并复用与 Windows/Linux/macOS 相同的紧凑桌面密度/type ramp；手机/平板 UA 必须保持移动端导航和标准触控密度。Web 的 Flutter `TargetPlatform` 只作为渲染平台信息，不得覆盖 UA 设备类别。
- 浏览器 User-Agent 通过 `dart:js_interop` 的窄 Web adapter 获取，并用 `dart.library.js_interop` 条件导入隔离非 Web 构建；标准模板自动传播不得因此要求业务工程新增第三方依赖。

### 5. 项目唯一身份与 Release 签名
- **绝不从技能/模板复制私有 keystore、签名密码、release.properties、现有证书指纹、生产凭据或其他 secret。**可复用模板不包含这些内容。
- 初始化完成前物化新项目自己的 application/package/binary/display identity，并移除模板占位标识。
- Android 为项目创建新的持久 Release keystore，或从安全备份恢复同一项目既有 key。凭据只写入 gitignored 本地文件；导出匹配的公开 X.509 证书到 `android/app/signing/release.cer` 并提交该公开证书作为连续性锚点。Release 只能使用专用 signing config，禁止回退 debug signing。
- 已建立签名后，活动 keystore 证书必须与仓库中的公开证书做直接字节一致性检查；缺失或不匹配时 Release 必须失败，禁止静默生成替代 key。

### 6. 模板物化
- 推荐基线：`templates/initialized_blank_flutter/` 或 `templates/initialized_blank_flutter.zip`。
- `standard_template_manifest.json` 列出的文件由标准模板自动更新器管理。业务代码应放在这些文件之外；若确需 fork，先从本地自动更新 manifest 中移除对应文件。
- 基线只包含非 secret 的 shell/theme/escape/window/platform 脚手架、维护中的标准复用控件、空白页面和模板 metadata；不得包含展示/业务页面、build cache、`.dart_tool`、keystore、密码、release properties 或有效完成回执。
- 基线包含 `.flutter-app-design-template.json`；可以把其中结构检查作为证据，但仍必须完整执行本初始化并在项目唯一步骤通过后创建真实回执。

## 首次运行验证门

写入 `state=complete` 前执行并记录所有适用检查：
- `dart format` / `flutter analyze` / `flutter test`。
- 薄 Dart 边界源码检查：普通页面/Widget 不直接出现 `MethodChannel` / `EventChannel`、`dart:ffi`、`dart:io`、协议解析、持久化、重试/授权状态机或其他 core/platform 副作用；真正 OS 调用只位于类型化 `shared/platform` 或 shell adapter，raw platform/core payload 不进入页面/Widget。
- Windows Debug 构建与共享壳 contract 测试；验证自绘标题栏、DPI、窗口约束、DWM、caption channel、Escape shell、Material 3、route underlay/motion 以及模板声明的 Windows 标准控件 bridge。具体壳层几何参数由源码/测试验证，不在技能文本重复。
- Web 验证至少覆盖桌面 UA 与手机 UA 的平台分类、导航形态与桌面密度，并执行 `flutter build web --release`，确保 `dart:js_interop` 浏览器分支真实编译通过。
- Android 验证禁止主动生成 Debug APK/AAB。使用源码检查验证 edge-to-edge、高刷新、Release 签名隔离及标准 Android bridge；项目唯一 Release key 物化后再构建 Android Release。签名物化或 Release 构建失败时初始化失败，回执保持 incomplete，禁止用 Debug 包替代。
- secret scan 证明可复用模板不包含 keystore/password/release properties；验证 receipt/template JSON schema 与 UTF-8。
- 若来自打包模板，直接比较归档 entry 集合与 `templates/initialized_blank_flutter/` 文件字节；无需 checksum sidecar。

全部通过后，才写入/更新 `.flutter-app-design-init.json`，确保 `completedChecks` 非空并记录真实验证时间。

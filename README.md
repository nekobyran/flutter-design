# FlutterDesign / Luma UI Lab

FlutterDesign 是面向 Windows 与 Android 的 Material 3 设计系统、交互控件库和运行时展示应用。当前 vNext 使用两个 workspace package 作为 canonical owner：

- `package:flutter_design_ui/flutter_design_ui.dart`：Material 主题、opaque/backdrop surface、Windows 字体/DPI primitive、22 个应用自有控件、独立页转场、共享 motion system。
- `package:flutter_design_workspace/flutter_design_workspace.dart`：durable tab session、reorder、两阶段 detach/reattach、multi-view lifecycle 与 desktop backend。

Root `lib/src/shared/widgets/*` 仅保留兼容 export；新代码不得依赖重复实现。

## 当前设计能力

- **Material / Acrylic**：`ColorScheme` 始终保持 neutral/opaque；`FdSurfaceTheme` 单独表达 opaque 与 Windows backdrop 层级。Windows native bridge处理系统 backdrop、high contrast / remote session / composition fallback，并按 viewId 同步 secondary windows。
- **导航**：`AppAdaptiveNavigationBar` 使用一个 controller/state model。竖屏为 bottom bar；横屏为 232dp sidebar，>=1200dp 为 264dp；横屏 header 使用应用图标 + 粗体标题，可选快捷操作使用图标+标题胶囊，导航项使用图标+标题，一个移动指示器负责选中态并支持 reverse/reduced-motion。
- **多窗口标签页**：source session 先 reservation，再创建 pending secondary shell；窗口 ready 后才 commit ownership。reattach 等待真实 OS close completion，并保留 duplicate-ID、veto、manual close、orphan recovery 与 `canClose` 语义。
- **Motion**：`AppMotionSpec`、`AppMotionController`、`MorphProgress`、fixed-step integrator 与 8 类 reusable scene 统一管理 motion；MaterialDialog、DynamicIsland、Sidebar、Toast、SeamlessCard、CategoryBar、MultiSelect 等统一尊重 reduced motion。
- **DPI / Typography**：Flutter hairline 使用 physical pixel / `thickness: 0` 语义，native caption 使用 round-to-nearest scaling；Windows 字体以 Segoe UI 为主，只把 `Microsoft YaHei` 作为中文 glyph fallback。
- **Flutter/Kotlin parity**：共享控件的尺寸、状态、Material role、导航与 motion token 同步；Windows/MVD/Acrylic/native DPI 规则只属于 Flutter/Windows，不要求 Kotlin 实现。

## Public consumer smoke

独立 consumer 位于 `tool/package_consumer_smoke`，只通过 public barrel 导入：

```dart
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
```

CI 会分别执行 resolve / analyze / test，防止 public export、constructor contract 或 package ownership 回退。

## CLI / MCP

FlutterDesign 只有一套 domain action 实现：`tool/flutter_design_domain.dart`。

```powershell
dart run tool/flutter_design_action.dart resolveWorkspace
dart run tool/flutter_design_action.dart formatCheck
dart run tool/flutter_design_action.dart testRoot
dart run tool/flutter_design_action.dart buildWindowsRelease
dart run tool/flutter_design_action.dart buildAndroidReleaseSlim
```

`tool/flutter_design_mcp.dart` 通过 stdio JSON-RPC 暴露同一 domain action；PowerShell CLI 只是兼容 adapter，不再复制构建/测试语义。

## Release gate

GitHub workflow 分为：

1. `runner-probe / ubuntu-latest`
2. `quality / ubuntu-latest`：workspace resolve、format、UI/workspace/root analyze+test、public consumer smoke、blank template、Kotlin verifier、template ZIP parity
3. `android-release / ubuntu-latest`：Android release signing contract + split/obfuscated Release APK
4. `windows-release / windows-latest`：Windows native contract + root/template Windows Release

当前 vNext **尚未发布**。Release/tag/receipt 只能从同一最终提交在上述 gate 全部实际 PASS 后生成；源码 SOURCE PASS 不替代执行证据。

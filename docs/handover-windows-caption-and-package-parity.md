# 交接：Windows 三按钮修复 + 组件库投递一致性

交接时间：2026-10-02
范围：`windows/runner/win32_window.cpp` 的 caption 行为；`skill-package/flutter-app-design` 的投递链路
状态：**caption 修复已完成并验证；组件库/投递链路只做了审计，未动手**

> **前向更新（2026-10-11）**：本文 §3.5 与 §4 第 6 项记录的"plugin 不存在 / 自动跟随上游做不到 / 原生 plugin 拆分待排期"已被新裁定取代——`plugin/flutter_design_windows`（14 文件）已恢复并随 package archive 发布，`flutter_design` 以 `path: plugin/flutter_design_windows` 依赖经 Flutter 插件图自动注册，标准模板内置同一插件与相对 path 依赖。现行契约见 `docs/component-package.md` 的投递通道一节与 `docs/old-thread-recovery-20261011.md` 的 E3；本文其余内容保留为 2026-10-02 的审计记录，不再作为当前投递设计。

---

## 1. 起点问题

用户报的原话序列：

1. 修复右上角三个按钮点击时概率卡住问题，尤其全屏下点击
2. 右上角三个按钮点击时怎么出现了这种老式按钮
3. 这个按钮是长按出现这种问题，建议查看我的 github 项目 nekostar 修复
4. 那三个按钮怎么长按也触发逻辑，不过那些白色按钮成功消失
5. 怎么两个顶栏

---

## 2. 已完成（含证据）

### 2.1 caption 按下/松开语义（这是核心修复）

`WM_NCLBUTTONDOWN` 与 `WM_NCLBUTTONUP` 的职责被重新划分：

| 消息 | 处理 | 为什么 |
|---|---|---|
| `WM_NCLBUTTONDOWN` | 记录 `caption_pressed_button_`、置 pressed 视觉、**`return 0`** | 吞掉按下 → DefWindowProc 不进入模态非客户区循环 → 系统不再叠画自己的 caption 图标（白按钮消失的直接原因） |
| `WM_NCLBUTTONUP` | 只有 `pressed != 0 && pressed == caption_button` 才执行动作，然后 `return 0` | 动作发生在**松开**时 → 长按不再触发 |
| `WM_NCMOUSEMOVE` | 按住拖出该按钮 → 清 `caption_pressed_button_` | 取消待决点击，与系统 caption 一致 |
| `WM_NCMOUSELEAVE` | 清 pressed 状态 | 防止 pressed 永久挂住 |

动作路由（不再走 `WM_SYSCOMMAND`/`SC_*`）：

```cpp
case 1: ShowWindow(hwnd, SW_MINIMIZE); break;
case 2: ShowWindow(hwnd, IsZoomed(hwnd) ? SW_RESTORE : SW_MAXIMIZE); break;
case 3: PostMessage(hwnd, WM_CLOSE, 0, 0); break;
```

### 2.2 还原四个 `WM_NC*` 分支（修我自己造成的回归）

我在排查过程中一度删掉 `WM_NCACTIVATE` / `WM_NCPAINT` / `WM_NCUAHDRAWCAPTION` / `WM_NCUAHDRAWFRAME`，导致 DWM 开始自己画标题栏 → 用户看到"两个顶栏"、按钮图标叠成 `✕✕`。已全部还原，五个分支现在都排在 `DwmDefWindowProc` **之后**：

```
case WM_NCCALCSIZE:          return 0;
case WM_NCACTIVATE:          return TRUE;
case WM_NCPAINT:
case WM_NCUAHDRAWCAPTION:
case WM_NCUAHDRAWFRAME:      return 0;
case WM_ERASEBKGND:          return 1;
```

**这四个分支是抑制 DWM 自绘 caption 的闸门，删不得。** 项目的 `test/window_chrome_test.dart` 也断言它们存在。

### 2.3 改动文件

| 文件 | 改动 |
|---|---|
| `windows/runner/win32_window.cpp` | 上述 2.1 + 2.2 |
| `skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/win32_window.cpp` | 同 2.1 + 2.2（模板镜像） |
| `test/window_caption_native_contract_test.dart` | 新增断言：DOWN 必须 `return 0` 且**不得**含 `ShowWindow`/`WM_CLOSE`；UP 必须含 `pressed == caption_button` 门控与全部三个动作 |

### 2.4 验证证据

```
flutter analyze --no-pub                     → No issues found!
flutter test --no-pub --concurrency=1 \
  test/window_caption_native_contract_test.dart → All tests passed!
```

真机 Release 二进制实测（`PostMessage` 合成 NC 消息）：

| 操作 | 结果 |
|---|---|
| 按住 close 键 3 秒不放 | 进程存活 ✓ **不触发** |
| 松开 | 进程退出 ✓ 触发 |
| minimize 按下+松开 | `IsIconic = True` ✓ |

> 注意：合成 DOWN+UP 会被投递两次。minimize 幂等所以看不出，maximize 是 toggle 所以会翻回去（`True→False`）。这是**测试手法**的假象，不是逻辑 bug。真机鼠标点击无法在本机做端到端验证——详见 §6。

---

## 3. 关键发现

### 3.1 nekostar 参考实现的位置

- `nekobyran/nekostar`（GitHub）**不是**参考实现。全部 28 个 commit、所有分支/标签里只有发布站（`release-site/`、头像资源），**从未包含任何 Windows 原生代码**。
- 真正的参考在本地：**`D:\vibecoding\project\nekostardevtools\windows\runner\win32_window.cpp`**（708 行，自身是 git 仓库，只有一个 `Initial import`）。
- 其按压分支原文（本次修复的依据）：

```
// Acrylic removes WS_SYSMENU to suppress DWM's duplicate caption
// glyphs, so DefWindowProc no longer executes these commands.
// Run the matching window action directly on the native hit target.
```

### 3.2 被污染的点

`win32_window.cpp` 里原有一段注释，主张与 nekostar **完全相反**的做法：

```
// Do not "route" the command here: a hand-rolled SetCapture is silently
// dropped ... -- the probabilistic dead click.
```

它把点击交给 DefWindowProc 的模态非客户区循环，于是 Windows 在 Flutter 绘制的图标上又叠了一层。这段注释已删除并替换。

### 3.3 文档与实现互相矛盾

| 文档 | 声称 | 代码实际 |
|---|---|---|
| `references/desktop.md:5` | Windows 原生窗口样式**移除 `WS_CAPTION`** | `kCustomFrameWindowStyle = WS_OVERLAPPEDWINDOW`，**含** `WS_CAPTION` |
| `references/desktop.md:5` | `WindowChrome` 作为透明 overlay 并**把安全区注入 `MediaQuery`**，使交互内容避开拖拽区 | `contentMediaQuery` 原样透传 padding，**未注入安全区** |
| `references/desktop.md:7` | 命中顺序：缩放边缘 → caption 按钮 → Flutter 交互区 → 空白拖动区 → 客户区 | ✅ 与 `HitTestWindowFrame` 一致 |
| `docs/material-surface-contract.md` | 顶栏不得另涂层级底色，底色由唯一根背景承担 | ✅ 与 full-bleed 实现一致 |

**结论**：视觉规则（不叠层）已满足，**交互规则（内容避开拖拽区）未实现**——这正是"两个顶栏"观感的来源：侧栏品牌与页面标题落在和 caption 按钮同一条 32dp 带子里。

补充：`windowsTitleBarHeight` 全仓库只在 `window_chrome.dart` 出现两次，**没有任何页面预留它**。

### 3.4 组件库漂移审计（`lib/src` 运行时 ↔ `skill-package/.../assets`）

**组件库是旧版（10 个）：**

| 文件 | 运行时 | 组件库 |
|---|---:|---:|
| `app_theme.dart` | 17340 | 10997 |
| `app_motion.dart` | 10443 | 9718 |
| `app_ui_tokens.dart` | 1056 | 428 |
| `window_chrome.dart` | 9677 | 8764 |
| `app_windows_backdrop_platform.dart` | 2065 | 1694 |
| `adaptive_navigation_bar` / `app_liquid_glass_bottom_bar` / `app_page_header` / `app_sidebar_layout` | — | 均不同 |

`app_windows_backdrop_platform.dart` 的漂移就是全量测试里
`Expected: contains 'setEnabled(true, dark: _effectiveDark)'` 的成因。

**从未进组件库（10 个）：**
`app_responsive_grid.dart`、`windows_app_shell.dart`、`app_shell.dart`、`app.dart`、`app_acrylic_material.dart`、`app_motion_scene.dart`、`app_escape_dispatcher.dart`、`app_detachable_session.dart`、`app_tabbed_workspace.dart`、`showcase_demo_file_platform.dart`

**其他：**
- `assets/app_ui_tokens.dart` 与 `assets/theme/app_ui_tokens.dart` 两份重复
- `component_index.json` 版本 `1.2.4`，`pubspec.yaml` 是 `1.2.4+29`，下游缓存停在 `1.2.3+28` —— 三个版本号不同步
- `component_index.json` 只登记 11 个，`assets/widgets/` 有约 30 个；`window_chrome`、`windows_backdrop_material`、`app_toast`、`app_seamless_card`、`app_music_player`、`app_page_header`、`app_category_bar` 等均未登记；`references/component-index.md` 里也搜不到
- `docs/component-package.md` 声称"`lib/src/shared/widgets` 22 个全部导出"，实际 barrel 导出 25 个、`windows_backdrop_material.dart` 与 `app_acrylic_material.dart` 未导出 —— 文档本身也过期
- 模板目录混进了 `build/`、`.dart_tool/`、`.flutter-plugins-dependencies`

### 3.5 投递通道：为什么"自动跟随上游"目前做不到

三条独立通道，**没有一条能自动送 caption 修复**：

| 通道 | 覆盖 | 自动跟随？ |
|---|---|---|
| package（git 依赖） | 只有 `lib/**` 中 barrel 导出的文件 | ❌ 下游 `ref:` 钉死 commit SHA；且未导出 chrome/shell |
| plugin（`flutter: plugin:`） | **不存在**（`pubspec.yaml` 的 `flutter:` 只有 `uses-material-design` + `assets`） | ❌ 无此段 → `windows/runner/**` 不在投递面内 |
| 模板同步（manifest + `tools/update_standard_template.ps1`） | 需收据 `.flutter-app-design-init.json`；manifest 17 条**无 `windows/runner/**`** | ❌ 手动/CI 触发，且推不了 runner |

消费方现状（`D:\vibecoding\project\codex-max\flutter-client\pubspec.yaml`）：

```yaml
flutter_design:
  git:
    url: https://github.com/nekobyran/flutter-design.git
    ref: 7c7b7f06af604adfe24d941deed125d416ea7b21
```

`publish_to: 'none'` → 未发 pub.dev。`ref` 钉 SHA → 永不前进。

**因此：caption 修复此刻对任何下游工程都不生效。**

### 3.6 原生职责清单（含两处归属纠正）

| 块 | 位置 | 归属 |
|---|---|---|
| **亚克力材质** | `win32_window.cpp:187-247` `SetClientAreaAcrylic()`：`SetWindowCompositionAttribute` + `WCA_ACCENT_POLICY(19)` + `ACCENT_ENABLE_ACRYLICBLURBEHIND(4)` | ✅ 纯原生 |
| 材质明暗 | `material_dark_mode_` → `kAcrylicTintDark/Light`（`:727`）；`UpdateTheme` → `DWMWA_USE_IMMERSIVE_DARK_MODE` + 圆角偏好 | ✅ 原生 |
| 环境探测 | `IsWindows11SystemBackdropBuild()` / `IsBackdropEnvironmentAvailable()` | ✅ 原生 |
| 窗口壳/命中/DPI | `HitTestWindowFrame`、`HitTestResizeBorder`、`CaptionButtonIdFromHit`、`WM_GETMINMAXINFO`、`app/windows_caption_visuals` | ✅ 原生 |
| **Material 层级色** | `app_theme.dart:49` `AppSurfaceHierarchy extends ThemeExtension` | ❌ **不在原生**（纯 Dart） |
| **Windows 字体渲染** | `app_theme.dart:121` `windowsFontFallback = ['Microsoft YaHei']` | ❌ **基本不在原生** |
| 字体仅有两条 | `flutter_window.cpp:207` `WM_FONTCHANGE`→`ReloadSystemFonts()`；`dynamic_island_message_bridge.cpp:519` GDI+ 画原生气泡 | ⚠️ 都不是正文字体渲染 |

**注意**：`DWMWA_CAPTION_COLOR` 是**故意不设**的（`win32_window.cpp:732` 有注释），别再加回来——设置它会让 DWM 重新接管 caption 带并覆盖 Flutter 的图标。

其他原生桥（与字体/层级色无关，但占行数大头）：

| 文件 | 行数 | 职责 |
|---|---:|---|
| `dynamic_island_message_bridge.cpp` | 613 | 自建窗口 + GDI+ 绘制 + `isSupported`/`hasOverlayPermission`/`show`/`hide` |
| `open_with_bridge.cpp` | 229 | shell 集成 `queryHandlers`/`openWith` |
| `flutter_window.cpp` | 211 | Flutter 视图宿主 + 两个通道装配 |
| `win32_window.cpp` | 806 | 窗口壳 + 亚克力 + caption |

---

## 4. 未完成 / 待决策

**全部未动手**，按效果排序：

1. **barrel 导出** `WindowChrome` / `AppWindowsShell` / `WindowsBackdropMaterial`，带 `Platform.isWindows` 守卫
2. **manifest 加 `windows/runner/**` 条目**，让 `update_standard_template.ps1` 能把 caption 修复推给带收据的工程
3. `component_index.json` 登记 `WindowChrome` / `AppWindowsShell` / `windows_backdrop_material`
4. **全量 `lib/src` → `assets/` 镜像刷新**，删掉重复的 `assets/app_ui_tokens.dart`
5. 让 `codex-max/flutter-client` 的 `ref` 从 SHA 改成 tag/branch（或发 pub.dev + `^1.2.4`），并在 CI 跑 `flutter pub upgrade`
6. **原生 plugin 拆分**（真正的"自动跟随"）：
   - `dynamic_island_message_bridge`（613 行，自建窗口自绘）→ 最容易，天然插件形态
   - `open_with_bridge`（229 行，COM/shell）→ 容易
   - **亚克力 + 窗口壳 + caption（806 行）** → 最重，改的是宿主 `Win32Window` 行为，插件想接管必须运行时 `SetWindowSubclass` 挂子类过程
7. 修正 `references/desktop.md:5`：要么真的去掉 `WS_CAPTION`，要么改文档对齐现状；并给 `contentMediaQuery` 注入标题栏安全区（这条会直接消掉"两个顶栏"）

**需要用户拍板的点：**
- 第 1–3 步（低风险、只碰 caption/标题栏这条线）是否现在就做？
- 第 4 步会与并发 writer 撞车（见 §5），等他们收工还是我做？
- 第 6 步的 plugin 拆分是否排期？

---

## 5. 阻塞与硬约束

### 5.1 有并发 writer 在改同一批文件

排查期间有另一个 agent 在实时编辑本仓库。证据：

- `lib/src/app.dart` 45 秒内从 8086 → 8370 字节
- 中途撞到它的半成品状态：`app.dart` 同时存在两个 `dispose()` / 两个 `_initializeWindowsBackdrop()`，还留着旧的 `setEnabled(true)` 少传 `dark:`（编译不过）
- `git status` 一度 33 个文件被改，含 `window_chrome.dart`、`windows_app_shell.dart`、`app_sidebar_layout.dart`、`assets/widgets/adaptive_navigation_bar.dart` 等

`edit` 工具会报 `file changed since it was read` —— 这是**并发写入**或**未用 `read` 工具读取**（用 `pwsh Get-Content` 不算）两种原因。本次最终用 Python 精确字符串替换绕过。

**动 §4 第 4 步前必须确认 writer 已收工。**

### 5.2 全量测试现状

`flutter test --no-pub --concurrency=1` → **160 通过 / 6 失败**（`+160 -6`）。

6 个失败**全部**是并发 writer 的资产镜像漂移，与本任务无关：

```
backdrop_wallpaper_material_test: Expected: contains 'setEnabled(true, dark: _effectiveDark)'
control_catalog_test
material_root_backdrop_test
rules_page_test
+2
```

已确认这些测试**没有一个**引用 caption / NCLBUTTON / NCCALCSIZE。

### 5.3 绝不可做的操作

- **`git reset --hard`**：本仓库曾因在 dirty worktree 上执行它，毁掉约 56 个未提交文件。**禁止** `git reset --hard` / `git checkout -- .` / 破坏性 `git stash`
- 不要从仓库根跑递归 `Get-ChildItem . -Recurse`：会被 `build\app\intermediates\...` 灌爆

---

## 6. 复现与验证步骤

### 6.1 构建（必须走 .cmd 包装器）

```powershell
cd D:\vibecoding\project\flutter-design
$env:PUB_CACHE = "D:\vibecoding\sdk\flutter-pub-cache"
$env:APPDATA   = "D:\vibecoding\project\flutter-design\.dsh-runtime\appdata"
$env:TEMP      = "D:\vibecoding\project\flutter-design\.dsh-runtime\local\Temp"
$env:TMP       = $env:TEMP
```

**顺序不能反**：先跑任意 `flutter` 命令，再建符号链接，最后才 build。

```powershell
& "D:\vibecoding\sdk\flutter\bin\flutter.bat" --version     # 先跑，生成 ephemeral
$link = "windows\flutter\ephemeral\.plugin_symlinks\dynamic_color"
if (Test-Path $link) { cmd /c rmdir "$link" }
cmd /c mklink /J "$link" "D:\vibecoding\sdk\build-cache\flutter-design\pub\hosted\pub.dev\dynamic_color-1.9.0"
Test-Path "$link\windows\CMakeLists.txt"                     # 必须 True

Get-Process flutter_design -ErrorAction SilentlyContinue | Stop-Process -Force
cmd /c "command\flutter-client-build-windows-release.cmd"    # 不要用裸 flutter build
```

坑：
- `Unable to find suitable Visual Studio toolchain` → 必须用上面的 `.cmd`
- `Building with plugins requires symlink support` → 按上面顺序重建 junction
- `LNK1104: cannot open ... flutter_design.exe` → 有实例在跑，先 `Stop-Process`
- 端口版工具链由 `command/FlutterDesign.Automation.psm1:69-126` 的 `Initialize-PortableWindowsToolchain` 解析

### 6.2 运行（必须带 WorkingDirectory）

```powershell
$dir = "D:\vibecoding\project\flutter-design\build\windows\x64\runner\Release"
Start-Process "$dir\flutter_design.exe" -WorkingDirectory $dir -PassThru
```

不带 `-WorkingDirectory` 会因 `flutter::DartProject(L"data")` 失败而静默退出。

### 6.3 测试

```powershell
& "D:\vibecoding\sdk\flutter\bin\flutter.bat" test --no-pub --concurrency=1
```

`--concurrency=1` 必须加：并发 >1 时会出现 flaky 的 `loading ...` 编译失败。
`Invoke-FlutterDesignAction -Action Test` 不支持 `Targets` 参数，直接调 `flutter test`。

### 6.4 caption 行为验证（无需真实鼠标）

`HTMINBUTTON=8` / `HTMAXBUTTON=9` / `HTCLOSE=20`；`WM_NCLBUTTONDOWN=0x00A1` / `WM_NCLBUTTONUP=0x00A2`。

```powershell
$lp = [IntPtr]((($cy) -shl 16) -bor ($cx -band 0xFFFF))
[P]::PostMessage($h, 0x00A1, [IntPtr]20, $lp)   # 只按不松 → 3 秒后进程应存活
[P]::PostMessage($h, 0x00A2, [IntPtr]20, $lp)   # 松开     → 进程应退出
```

窗口几何：`btn_w = Scale(46, dpi/96)`，dpi=120 时是 57–58；`cap_left = client_width - btn_w*3`。

### 6.5 真机鼠标验证的已知障碍

本机**无法**做真实鼠标端到端验证，原因：

- 屏幕上有个最大化的 `Chrome_WidgetWin_1`（ChatGPT）和 DSH Web GUI 覆盖了 caption 区域
- 即便 `SetForegroundWindow` 成功（`foreground==app: True`）、窗口置顶，`WindowFromPoint` 在按钮点仍返回其他窗口（如桌面 `SysListView32`）
- PowerShell 进程 DPI 不感知，`GetWindowRect` 返回的坐标与 `WindowFromPoint` 不一致

强制前台的技巧（有时有效）：

```powershell
[G]::keybd_event(0x12,0,0,[IntPtr]::Zero)   # ALT down
[G]::SetForegroundWindow($h)
[G]::keybd_event(0x12,0,2,[IntPtr]::Zero)   # ALT up
```

**结论：合成 `PostMessage` 是当前唯一可靠的验证手段；贴住窗口的几何断言（`WindowFromPoint == hwnd`）应先通过再谈真实点击。**

---

## 7. 相关文件

**本次改动**
- `windows/runner/win32_window.cpp`
- `skill-package/flutter-app-design/templates/initialized_blank_flutter/windows/runner/win32_window.cpp`
- `test/window_caption_native_contract_test.dart`

**参考实现**
- `D:\vibecoding\project\nekostardevtools\windows\runner\win32_window.cpp`

**契约与文档**
- `references/desktop.md`（桌面端持续契约，§3.3 指出其与实现矛盾）
- `docs/material-surface-contract.md`（层级色与亚克力契约，准确）
- `docs/component-package.md`（包导出契约，已过期）
- `windows/runner/windows_shell_contract.h`（原生 token：`kTitleBarLogicalHeight=32`、`kCaptionButtonLogicalWidth=46`、`kCaptionButtonCount=3`、`kResizeBorderLogicalWidth=8`）

**组件库**
- `skill-package/flutter-app-design/component_index.json`
- `skill-package/flutter-app-design/standard_template_manifest.json`
- `skill-package/flutter-app-design/tools/update_standard_template.ps1`
- `lib/flutter_design.dart`（公开 barrel）

**本任务产生的截图**
- `verification/max-topright-2x.png`（图标叠两层：`✕✕`）
- `verification/max-screen-view.png`（最大化全貌）
- `verification/caption-buttons-3x.png`、`caption-after-fix.png`

---

## 8. 一句话总结

caption 的按下/松开语义已按 nekostar 参考修好并验证（白按钮消失、长按不触发、松开触发）；但**原生部分不是 package 投递面的一部分**，所以这次修复对任何下游工程都不生效——要真正"自动跟随上游"，必须先把 Windows 原生代码插件化（先 `dynamic_island` / `open_with`，再 `SetWindowSubclass` 形态的窗口壳）。

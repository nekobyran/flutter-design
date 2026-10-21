# 主从比例条：返回状态与完整比例范围

## 当前实现

- `AppVerticalSplitRatioHandle` 默认范围为 1/7～6/7，即左右 pane 1:6～6:1。
- 路由覆盖与返回清除拖动、键盘高亮、hover 和越界位移。鼠标未移动时的合成 enter，以及恢复的焦点，都不会把条再次放大。实际鼠标移动恢复 hover；Left/Right/Home/End 才激活键盘调整，Esc 等未处理键不激活。
- 松手后保持 4dp；拖动仍为 1:1，越界仅有 20% 视觉阻尼、24dp 限幅和现有弹簧回位。
- 标准并列布局先扣除 24dp 拖动命中区再计算 pane 比例；侧边栏上下文型的拖动区覆盖在边界上，不扣除布局宽度。非可调布局保留原始默认宽度；可调布局不再受默认固定像素上限限制，产品仍可显式传入宽度上下限。
- 设置页移除 304～500dp 二次限制，记忆实际提交宽度。公共 `AppMasterDetailContentViewport` 在窄 pane 内提供横向滚动，设置主内容最小 200dp、详情内容最小 320dp；pane 的实际比例不受影响，纵向控制器与子树状态仍保留。

## README 结构符合情况

修复落在 public Flutter package 组件。展示设置页只组合公共视口、公共比例布局和官方 ListTile/RadioListTile/SwitchListTile。Flutter asset 与空白模板同步；组件索引登记公共内容视口。新项目按 Flutter Design 初始化和 manifest 更新即可继承；普通 flutter create 本身不包含这些修复。

## 开源依据

参考 [toshiaki-h/split_view](https://github.com/toshiaki-h/split_view) 的 grip-excluded extent 与 normalized pane weight 计算。保留本 package 已验证的手势识别、动画与弹簧语义。

## 验证

- 鼠标保持原位，连续两次 push/pop 后实际 bar 宽为 4dp；再移动鼠标恢复 8dp hover，调整键恢复 12dp active；Esc 无效。
- 两种公共主从布局和两种真实展示页实际 pane 宽度达到 1:6、6:1。
- 设置页在 920dp 最小横屏断点完成两端调整和松手提交，无 RenderFlex/ListTile overflow。
- 合并后 Flutter analyze 无问题。
- 本线程 1.3.1+37 Windows Release 构建与独立消费者打包成功：`build/package/flutter_design-1.3.1+37.zip`。

## 交付状态

本线程 1.3.1+37（模板 v18）完成 Android 三 ABI 构建，读出 versionName=1.3.1 / versionCode=2037；比例修复源码已推送并进入上游 1.3.1+38（模板 v19）。合并保留上游锚定下拉框的原位卡片形变与逐项渐显。

Windows 原生集成测试通过，包含 12dp 拖动、4dp 松手、连续两次路由返回保持 4dp、Esc 不激活和 1:6/6:1 两端实际几何；真实 Windows 引擎输出五张渲染图。本线程的构建证据不代表后续上游版本的产物验证。

复测命令：`pwsh -NoProfile -File command/Test-SplitRatioNative.ps1`。脚本编译独立测试入口，只在本次测试运行目录补入 SDK 的 Debug CRT；这些调试 DLL 不进入正式 Release。测试窗口自动化由 Flutter 测试绑定执行，不依赖前台鼠标，并输出本地 PASS/FAIL 与五张 PNG。
## 2026-10-08 交付复核

- 已前向合并 origin/main 的 1.3.2+39 与 MCP 后续更新；比例代码保持不变。
- 下载正式 v1.3.2 的 flutter_design-1.3.2+39.zip，直接逐字节比较比例条、两种主从布局、设置页四个文件，全部与当前源码相同。
- 最新合并树 Windows 原生测试重新通过；证据目录为 build/native-ratio-runtime-20261008000134/evidence，包含 PASS、active/released/returned/one-six/six-one 五张真实引擎渲染图。
- 四文件 Widget test 批次37项通过，比例条4项被宿主中断；比例条单独复跑5项全部通过。Flutter analyze 无问题。
- DSH 快速模型只读审查120秒超时无产出，由主 agent 继续核查；总任务其他目标仍独立待办。

## 2026-10-17 桌面主导航握纹样式

主导航使用公共 `AppSplitRatioHandleStyle.navigation`，命中区 32dp，细柄 4dp、悬停 10dp、操作 14dp，中心为三点握纹；标准主从默认样式保持原有尺寸。主导航宽度在正文最小宽度允许时为 160–480dp。松手与返回页面状态由同一公共组件维护。

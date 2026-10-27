# FlutterDesign MCP / Skill 强化转交文档

## 当前交付状态（2026-10-27 18:23）

- **FlutterDesign template40 已交付。** 源码 `9d6574c` 已推送 main；正式 Release `flutter-web-faststart-template40-20261027` 为非草稿、非预发布，包含模板、完整 package、manifest 与验证文件。package 携带 197 项 WebView 运行时/许可文件；归档 1,034 文件与 stage 逐字节一致。当前安装 Skill 的 317 个受管文件也与上游一致。
- **真实下游传播已通过。** `command/Test-UpdatePropagation.ps1 -FlutterExecutable <Flutter3.47.8>` 退出 0；公共更新 CLI、实时 path v1→v2（无需再次 pub get）、受管模板更新、业务 fork 保留、缺失 ownership 时明确失败且不改文件均通过。`Test-UpdatePropagation.ps1` 与 `Update-FlutterDesign.ps1` 现可显式选择同一 SDK；证据为 `.tmp/upstream-confirm-20261027/propagation40-exit.json` 和 `propagation40.log`。初始化回执已按 Web/package 迁移刷新至40，原生1.5.8验收继承并保留。
- **完整根测试单次通过。** Flutter3.47.8/Dart3.13.7 下以 `flutter test --no-pub --concurrency=1` 通过485项，exitCode=0，证据为 `.tmp/goal-closeout-20261023/sdk3478-serial-final/final-exit.json` 与 `regression-final.log`。此前并发 tester 的0xc0000005、分组补测和首次原生参数数组传递错误均保留；单并发通过不等于底层访问冲突原因已修复。完整 package 源与解压ZIP消费门禁也已退出0。
- **Neko 两端已发布并更新线上。** 干净发布检出 `startup-release-20261027` 的13个所属源码文件以 `640bc47` 正常推送 main；正式 Release `neko-web-faststart-20261027` 包含源码ZIP、成员/管理Web ZIP及verification.json，共4附件。已按 canonical Deploy 更新 `/community/` 与 `/123456/`，12项关键响应Brotli解压后与构建字节一致，MIME/CSP/COOP/COEP和按资源类别设置的缓存均通过。桌面/移动×两端的4个真实线上场景均零page/console/HTTP/request错误，真实Wasm、Flutter view和shell移除通过，截图已核看。本地固定5样本中位数仍为244.165/200.635ms；公网4个健康样本首帧为5653.91/3501.79/3763.875/82881.02ms，下载波动和慢样本保留，不与本地基线混算。证据在Neko发布检出 `.tmp/startup3478-online/`。原开发树HEAD仍为231ba34、28项staged不变；4项生成的Windows注册文件改动未提交。
- **保留的总体问题。** 整机黑屏/异常重启和API额度/限流目标仍未获得完整修复证据，整体目标继续。未修改BIOS、驱动或启动配置。CodexMax上下文写入仍返回 `workflow record exceeded the bounded size`，本节和continuation保存当前明确要求、交付事实与后续边界。

以下为此前过程记录，含当时未完成状态和原始失败。


## 2026-10-27 17:29 — 完整 package 分发门禁通过

正式 `Test-FlutterPackage.ps1 -SkipRootTests -FlutterExecutable <3.47.8>` 已返回 0，记录为 `sdk3478-package-vendor/exit.json`。验证覆盖源 package 与实际解压 ZIP 的依赖解析、公共组件查询、分析和逐文件消费测试，原 fixture 保持 untouched。归档脚本现按模板清单携带 flutter_inappwebview 的 48 项及 Windows 实现的 149 项运行时源码和许可文件，合计 197 项；此前的缺失依赖失败已保留。移动横屏消费断言已按独立居中纵列修正，桌面材质验证另行保留；密度、可空网格参数与当前规则编辑器消费测试同步到已发布公共契约。

Neko 两端全部 lib/test 分析也已退出 0，记录为 `startup3478-analyze-final/analyze-exit.json`。canonical 入口在 Pub 验证显式依赖覆盖后检查 Dart source/test，避免隔离工作树深度导致已发布相对路径的误报；两个测试代码 lint 已做无行为变化修正。新产物的两端 Wasm 构建、实际浏览器健康、五次桌面首帧及无浏览器拦截的 API 因果验证均已完成。接下来提交并发布 template40/package 源码，完成已授权线上部署和安装 Skill 传播；此处不提前宣称这些远端步骤完成。


## 2026-10-27 新 SDK 产物与因果验收进展

Neko 干净发布检出的 canonical `Build-CommunityFlutter.ps1 -Target web -App both` 已使用实际 stable Flutter 3.47.8 / Dart 3.13.7 完成，`startup3478-release/final-build-exit.json` 记录 exitCode=0，输出独立 `final-web/user` 与 `final-web/admin`。60 个 raw/br 关键文件齐全，30 对 Brotli 解压与原文件字节一致；本地生产契约服务器对 8 条页面、mjs、Wasm、字体 URL 验证 200、正确 MIME、Brotli、COOP/COEP 和缓存头，记录为 `startup3478-browser-primary/preflight.json`。

实际新产物的桌面和移动 user/admin 四种场景均零 page/console/HTTP/failedRequest 错误、真实 Wasm 传输、Flutter view 与 shell 移除通过。桌面追加到每端固定 5 次测量，完整保留用户端第一次 439.375ms 慢样本：user 首帧为 439.375 / 344.575 / 244.165 / 234.930 / 234.725ms，中位数 244.165ms；admin 为 200.635 / 210.695 / 206.835 / 199.285 / 199.255ms，中位数 200.635ms。与目标文件原始 366.3 / 340.1ms 基线对照为 -33.34% / -41.01%。这组数字反映新 SDK、公共启动壳及业务启动路径的组合结果；公共 preload 的单因素收益由前述同 Wasm 18 样本 A/B 独立支持。主代理已核看真实用户登录页、移动管理登录页、API 等待中的 Flutter 进度界面及恢复后登录页截图。原始数据和独立复核为 `startup3478-browser-primary/primary-new-sdk-review.json`。

因果验证采用单独的本地只读测试 API fixture，保留实际编译产物与静态资源，不开启浏览器请求拦截。user/admin 均在 info 响应仍被阻塞时完成 Flutter 首帧并移除 HTML shell，admin session 在 info 放行前已发出；两端零错误。该受控 fixture 数据仅用于时序证明，与真实 API 性能样本分开，证据为 `output/playwright/20261027-161317`。此前 browser route 拦截试验出现一次 MaterialIcons 字体 net::ERR_ABORTED，失败与 trace 保留；无拦截的四场景及本地 fixture 因果测试均无取消，未为该试验改动生产字体逻辑。

browser-only 控制器回归已在真实 Chrome 平台 2/2 通过，记录为 `startup3478-release/browser-startup-test-exit.json`。首次测试宿主 CanvasKit 404 的 console 原文保留；通过官方 Playwright CLI 给该自有测试浏览器补给同一 SDK 原始 CanvasKit 文件后，现有 iframe 正常执行两个原断言，SDK 和业务源码未修改。正式 Release 浏览器验收使用 Caddy 真实产物，不依赖该测试宿主路由补给。

FlutterDesign 新 SDK 下全部 78 个根测试文件的断言已由分组与隔离补全覆盖：分组通过数 103/68/91/41/52/34/53/42 合计 484，加独立 root toast 1 项为 485。`combined-coverage-review.json` 同时明确单次整轮／全部分组绿色仍为 false；第七组的 tester 访问冲突原记录与 Windows 事件保留，不将合并覆盖冒充单次完整成功。package/ZIP 消费门禁发现了三份陈旧 fixture：移动横屏仍要求桌面侧栏；桌面 14sp/32dp 与已发布 13sp/28dp 契约不符；网格可空自动参数和规则编辑器仍用旧断言。当前正在前向更新这些消费测试，保留桌面材质与规则实际加载验证，不修改正确的生产导航或放宽断言。

正式部署前的 canonical Inspect 已以已配置绑定地址返回 0；两仓远端 main 仍分别为 FlutterDesign c240f5a 与 Neko 186e2f6。尚未推送本轮源码、创建 template40 Release、更新线上、传播已安装 Skill 或刷新迁移回执。整机黑屏原因仍未证实，未修改 BIOS、驱动或启动配置。


## 2026-10-27 15:32 — preload 收益成立；测试宿主崩溃已定位到进程

同 Wasm 对照 `preload-20261027/runs/20261027-142947` 已结束。controller 58900 的终态为 completed / exitCode=0，自有 Caddy 30008 已停止。主代理逐份读取 18 个真实样本文件并独立复算：16 个桌面样本与 2 个移动健康样本均为零页面、控制台、HTTP 和请求失败，实际 Wasm 传输、Flutter view、shell 移除和 isolation 全部符合契约。真实 Flutter 首帧中位数从 242.335ms 到 217.665ms；8 对中 7 对更快，配对中位差 -34.950ms，超过半 control IQR 32.330ms 的预设门槛。结论支持公共 preload 修复；`primary-independent-review.json` 保存独立计算，桌面实际截图已核看为 Flutter 内社区骨架。该结论仅针对同一份冻结的 Flutter 3.47.7 / Dart 3.13.5 Wasm 与不同生成壳，不代替新 SDK、恢复后的业务启动或线上部署证据。

最新 SDK 的完整回归进一步按全部 78 个文件、每文件恰好一次分为 8 组，7 组退出 0，第 7 组仍有 root toast 套件未完成。`sdk3478-shards-primary/group-7.log` 的详细输出首次取得实际宿主退出码：flutter_tester PID 51948 以 -1073741819（0xc0000005）退出；Windows Application 1000 / RecordId 10862 对应同一 PID、同一 SDK 路径、同一异常。现已证实该次未完成包含测试宿主访问冲突，尚未取得原生堆栈，不能进一步断言其具体函数，也不能据此认定整机黑屏原因。原整轮与分组失败全部保留。独立 root toast、package/ZIP 消费门禁及 Neko 真实 Chrome 平台启动回归已经排入统一 gate，尚未计为通过。

两端 canonical 新 SDK Wasm 构建的第一次执行已生成产物并输出 `COMMUNITY_FLUTTER_BUILD_OK`，但代理的 detached 启动器未保存该次最终进程退出码；旧 result.json 是更早启动失败，不能改写为成功。已安排带持久退出码记录的最终 canonical 构建，使用独立 `final-web` 输出。正式发布、安装 Skill 传播、新迁移回执与线上更新继续等待对应门禁。


## 2026-10-27 SDK 3.47.8 安装与最终门禁续作

独立 SDK 已实际安装到 `D:/vibecoding/sdk/flutter-3.47.8-sdk/flutter`。自有旧解压等待进程 43532 经两次核对只有 conhost、目标目录不存在，取消后单线程解压，session 98874 exitCode=0；安装记录为 `font-observer27/sdk-install-current.json`。`flutter --version --machine` 与 `flutter channel` 实测 stable 3.47.8 / Dart 3.13.7，共享 SDK 未切换。首次版本输出含工具初始化日志，保留为 `sdk3478-version-initialization.txt`，再次实际运行产生可解析 `sdk3478-version.json`，没有把非 JSON 当完成回执。

新 SDK 的根工程 pub get、两个改动文件 format/analyze 均退出 0。完整测试在 `sdk3478-final31/test.log` 记录 482 项通过、`restored_extra_controls_test.dart` 三项 did not complete，退出 1；这三项随后在 `sdk3478-restored32/isolated.log` 隔离执行全部通过。原失败记录保留，根因尚未证实，最终全回归尚未通过；准备采用覆盖全部 78 个测试文件、每文件恰好一次的固定分组验证，不减少用例或放宽断言。初始化回执继续保持原状态。

Neko 干净发布检出的 user 控制器已前向恢复 Web 构造时同步绑定目标并设置 restoring；实际历史显示该逻辑曾被 ca1fdaf 删除。新代码保留当前下载、存储及通知功能，仅将 Web 目标确定移回构造；新增真实 browser-only 回归，尚待执行。独立审查已核对两端 main、公共 runtime、user/admin 状态与 admin info/session 同时启动的代码；真实 Release 的浏览器延迟 API 因果验证、最终两端新 SDK Wasm 构建和部署仍未完成。

同 Wasm preload A/B 的 16 个桌面样本已采集，日志中均无健康错误；控制进程 58900、采样进程 52400、自有 Caddy 30008 在读取时仍实际存活，移动健康样本及终态尚待读取。该实验使用冻结的 Flutter 3.47.7 / Dart 3.13.5 载荷，不能冒充新 SDK 或恢复后的业务代码验证。11 路由构建代理遇到额度不足并重试失败，已切换快速路由；尚无新构建成功声明。

移动横屏要求再次复核：公共源码、分发资产、空白模板三份导航源码字节一致；正式 1.5.8/8052 的 `android158-owned5-20261027/02-landscape-pages.png` 与 passed 报告显示五目的地居中纵排、图标上文字下，没有桌面标题、快捷操作和拖宽手柄。没有为重复要求改写正确代码；用户实际看到差异的具体入口仍待对应。CodexMax 原任务仍返回 bounded-size 错误，未直接改任务 JSON 或新建重复任务，证据继续保存在本文及 continuation。


## 当前交付基线与已否决候选（2026-10-27 13:40）

主题实验 `runs/benchmark27-20261027-130210` 已完成，controller 50140 exitCode=0，自有 Caddy 26572 已停止。主代理逐份读取 18 个样本文件：16 个桌面样本、2 个移动健康样本，全部 page/console/HTTP/failedRequest 为 0，Flutter view、shell 移除、isolation 和实际 Wasm 传输均通过。桌面首帧中位数为 control 224.415ms、主题缓存 candidate 243.690ms；独立重算配对中位差 +25.140ms，仅 1/8 对 candidate 更快，未达到 7/8 且负向超出半 IQR 15.052ms 的门槛。主题缓存补丁已否决，未整合或部署。`independent-review.json` 保存复核；桌面与移动截图已直接核看，中文及真实 Flutter 登录页正常。

该轮证明观察式 preload 可在完整样本中消除字体请求取消，尚未证明这项 preload 修复本身带来首帧收益。新的同 Wasm 对照实验正在 `ab/preload-20261027` 准备，baseline 为已发布 1.5.8 生成器，candidate 为当前公共修复，保持业务载荷相同。公共生成器的 base 顺序也已向前修正，新增顺序断言；这项后加的 HTML 顺序修复不冒充上述已结束样本的一部分。

完整 Flutter 回归第一次为 482 通过、2 失败：`control_catalog_pages_test.dart` 在加载前连接断开，`package_asset_parity_test.dart` 因旧 ownership 内容与新 bootstrap 不一致。原失败日志保留。模板 40 首次同步已通过 317 个受管文件 / 373 个归档条目 / zip_drift=0；metadata 的自动更新 sourceReleaseTag 现在随 manifest 同步。最终 base 顺序已通过公共 CLI 生成并复制回 source assets，正在第二次同步及完整回归，尚未计为最终通过。

初始化迁移的最新 stable 检查发现官方已于 10-23 发布 Flutter 3.47.8 / Dart 3.13.7，本地共享 SDK 仍为 3.47.7。官方 ZIP 已下载（HTTP 200、1,937,300,499 字节、23,094 个归档条目，归档 Dart version 为 3.13.7）；独立目录 `D:/vibecoding/sdk/flutter-3.47.8-sdk` 的解压任务 session 47901 / PID 43532 当前实际存活排队。共享 SDK 未切换，尚无新 SDK 构建或回执完成声明。

Neko 远端仍为 `186e2f6`。本地 `231ba34` 的父提交和与远端的 merge-base 都是旧 `3e214d9`，两者非线性接续，存在 469 个文件差异，不能整包并入。已从远端当前提交创建干净 detached 发布检出 `verification/startup-release-20261027`，不改主工作树与其暂存。用户端和管理端已在该远端源码接入公共 FastStart；必要 HTML/bootstrap 修改将通过公共 CLI 应用。主代理 session 58704 的应用任务实际排队中。两端最终构建、preload 收益判定、线上部署、新正式 Release、安装 Skill 传播与迁移回执仍待完成，整体目标保持进行中。

## Web 预加载取消：公共实现续作（2026-10-27 13:04）

已通过 Playwright CLI 官方 `tracing-start/tracing-stop` 获得网络证据，未执行此前被拒的自定义 CDP 脚本。证据目录为 Neko 实验 `theme-20261026/output/playwright/font-trace27/`：`trace-1793075613458.network` 显示字体三次请求（HTML font、FastStart fetch、引擎 fetch），最后一项 200 响应头后取消；`trace-1793076465065.network` 将 HTML 改为 `as="fetch"` 后减少为两次，但仍取消；`trace-1793076989608.network` 仅保留 HTML preload、让引擎消费时只有一次完整字体请求，没有取消。最后一项属于隔离诊断，未作为性能样本。

公共生成器现已采用 `as="fetch"` 字体预加载，并观察 link 的 load/error 或已经完成的 Resource Timing，不再主动 fetch 或读取同一预加载响应；Flutter 引擎消费响应，`runApp()` 仍与预加载并行。此前只消费 arrayBuffer 的候选已被替换。README 已记录 Flutter 开源字体读取实现。新的实际生成 bootstrap 回归覆盖 preload 未完成与已完成两种时序、禁止重复 fetch、runApp 并行；定向 5/5、format/analyze 与三次公共 CLI apply 均 exitCode=0，记录为 `.tmp/goal-closeout-20261023/font-observer27/`。空白模板与 shared asset 的 bootstrap 已生成，模板版本/ZIP/安装 Skill/新发布仍待同步，不能算进已发布 1.5.8。

线上 user/admin 的字体 HEAD 均为 200、Content-Type `font/ttf`、Cache-Control `public, max-age=31536000, immutable`。实验字体响应头已与线上对齐；每个样本仍使用新浏览器会话，零错误门禁不变。新受控运行是 controller 50140，`runs/benchmark27-20261027-130210`，当前实际进程存活并在 postprocess 共享队列等待；完整 Flutter 回归也已进入同一队列。公共 CLI 已重新生成带完整 criticalAssets 列表的两臂壳，诊断时清空数组的变体已移除，HTML/bootstrap 两臂字节一致，各自真实 Wasm 不同。正式 16 桌面加 2 移动样本、主题候选是否成立、最小整合和线上部署尚无新结论，整体目标继续进行。

## 1.5.8 正式交付（2026-10-27）

FlutterDesign `1.5.8+4052` 已正式发布：[v1.5.8](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.8)。源码提交 `c240f5a` 已以普通 push 更新 main，Release 为非草稿、非预发布，7 个附件均 uploaded，读回大小与本地一致；Source code archives 提供对应源码。发布读回记录为 `.tmp/goal-closeout-20261023/published158-readback.json`，公开验收报告随 Release 的 `verification.json` 提供。

六门禁均通过，包含 483 项完整回归、Windows Release、Web Wasm 和三 ABI Android Release；模板 39 为 317 个受管文件、373 个归档条目，安装 Skill 与下游传播字节一致。当前本地初始化回执已在真实运行验收通过后刷新到模板 39，43 项 completedChecks。

Android 最终验收改用本任务新建的独占 MuMu5 `FlutterDesign-158-QA`，Android 15/API35/x86_64、2 核/2GiB、780×1688/320dpi；官方 APK 读回 1.5.8/8052，冷启动 694ms。移动竖屏五入口底栏与横屏 80dp 居中纵列共用选择状态；设置分区与开关值经旋转保留；标准主从实际达到 1:6～6:1，右侧过拖可见、松手与重进恢复细条，独立详情返回正常。两段原始录像及逐帧检查确认设置页与标准主从的完整详情 surface 在位移中渐显。当前 `v158-android-runtime.json` 为 passed，并保留之前阻碍记录；新证据位于 `android158-owned5-20261027/`。MuMu5 已正常关闭，MuMu0/1 游戏及其他实例未操作，前台精确恢复、UI 锁释放。

桌面唯一快捷方式 `C:/Users/Administrator/Desktop/project/FlutterDesign.lnk` 已指向稳定的 `release/flutter-design-1.5.8/windows-final158/flutter_design.exe`。发布包实窗截图已核看为正常组件目录，进程使用 live handle 确认正常关闭 exitCode=0，前台精确恢复；记录为 `packaged158-launch-verified.json`。最初前台激活 API 报错，后以同进程 ALT + window-activate 计划成功完成，未将失败尝试计为通过。

Neko user 的主题候选两臂 native 行为测试各 4/4、Release Wasm 两臂独立命令回执均 exitCode=0；首帧性能尚无结论。首次后处理发现 SDK 对已有输出目录附带一项主 Wasm 元数据，导致 bootstrap 唯一字节差异；SDK 的实际主入口使用 compileStreaming(fetch(moduleUri))，不读取该项。实验仅独立移除两臂这项无效缓存元数据，保留引擎配置、各臂真实 Wasm 和完全一致的壳检查，未修改 SDK 或生产业务。`preloadCriticalAssets` 过去只等待 fetch 响应头，待交付修复改为消费 `response.arrayBuffer()` 并与 `runApp` 并行；native 生成的 bootstrap 运行回归 4/4、analyze 为 0 已过，但实际浏览器验证、模板传播与新发布都未完成，不能计入 1.5.8 已发布包。真实 A/B、候选整合及两端线上更新仍待完成。系统黑屏/异常重启原因仍未证实，整体目标继续进行。

Neko 部署通路已进一步核实：通过 CodexMax 已保存的 156 服务器配置、绑定其配置网卡，可以成功执行只读检查；同一绑定参数下，正式 `Deploy-CommunityWeb.ps1 -Action Inspect` 也已 exitCode=0。未绑定时连接在 SSH 认证前被关闭，不属于管理员凭据问题；没有修改服务器或凭据。后续部署沿用该正式入口与已核实绑定参数。2026-10-27 午间，`benchmark27-20261027-083027` 的 59260/45020/34852 在 08:48:08.5 系统重启后确认不存在且采样为空，不能算通过；执行器 33288 的 `runs/benchmark27-20261027-120656` 已于 12:12:59 终态 failed（exitCode=1），自有 server 36484 已正常 finally 停止，前三样本通过但 control-04 的 r0/r1/r2 三次均在同一字体 `/community/assets/assets/fonts/NotoSansSC-Regular.ttf` 报 `net::ERR_ABORTED`，全部拒收。

CodexMax 任务流本轮关键进度追加仍因 `workflow record exceeded the bounded size` 失败；两份转交文档和独立产物回执保留完整进度，未直接修改任务 JSON。

## 2026-10-27 午间续作（性能与 bootstrap 修复状态）

`benchmark27-20261027-083027` 的 59260/45020/34852 三个进程在 08:48:08.5 系统重启后确认不存在，采样目录为空，不能算通过；只读证据为 `.tmp/system-current-20261025/reboot-20261027-0848.json`（6008 记录上次关机 08:46:54，Kernel-Power 41 的 BugcheckCode 为 0）与该 run 的 `interruption-observed.json`。随后 33288 发起的 `runs/benchmark27-20261027-120656` 也已在 12:12:59 终态 failed（exitCode=1），自有 server 36484 正常 finally 停止：前三个桌面样本（control 1 个、candidate 2 个）通过，但 control-04 的 r0/r1/r2 三次都在 `/community/assets/assets/fonts/NotoSansSC-Regular.ttf` 报 `net::ERR_ABORTED`，全部拒收，仍不能写首帧性能结论。

`preloadCriticalAssets` 此前只等待 fetch 响应头；待交付修复改为消费 `response.arrayBuffer()` 并与 `runApp` 并行。生成的 bootstrap 在 native 运行回归 4/4 通过、analyze 为 0（`.tmp/goal-closeout-20261023/faststart-body27/`），但实际浏览器验证、模板传播和新发布都未完成，不能计入 1.5.8 已发布包。字体 `ERR_ABORTED` 连续三次仍按严格门拒收，不放宽 `failedRequest=0`；下一步做 CDP initiator/timing 诊断。

CodexMax `task-20260927234808-8500` 的目标追加再次因 bounded size 失败，未直接改任务 JSON。

## 移动横屏导航再次确认（2026-10-27，历史核查，已由 1.5.8 最终验收更正）

用户明确要求：移动横屏是独立移动侧栏，将竖屏底栏同组目的地居中纵向排列，每项图标在上、文字在下；桌面标题、快捷操作和拖宽手柄仅属于桌面侧栏。权威公共组件 `AppAdaptiveNavigationBar` 已以 `usesMobileRail` 和 `_MobileNavigationRail` 实现该契约，移动导航宽 80dp、`groupAlignment: 0`，与竖屏共用目的地、选中状态和回调。Android/iOS 原生平台不会因横屏宽度进入桌面平台集合；移动 Web 按移动 User-Agent 选择移动形态。实现复用 Flutter 官方开源 NavigationRail，README 已有来源链接。

本轮读取并核看 `android157-landscape-root.png`，确认 1.5.7 的五个根入口纵向排列、图标在文字上方，未出现桌面操作区或拖宽条。未变动导航源码，沿用 `v158-final/regression.log` 中四项对应回归和 483 项完整通过结果，不计为本轮新跑测试。旧根工作树仍存在 `desktopNavigation || media.orientation == Orientation.landscape`；它不是当前权威构建源。本节为历史核查：1.5.8 最终横屏验收已完成，以顶部 MuMu5 事实及本轮直接核看的 `android158-owned5-20261027/02-landscape-pages.png` 为准（rail 80dp、5 入口、iconAboveLabel 与 verticallyCenteredGroup 为 true、desktopHeaderOrActionsOrResizeHandlePresent=false）；旧快捷方式 `build/windows/...` 路径说明已过时，当前稳定快捷方式指向 `release/flutter-design-1.5.8/windows-final158`。

当前初始化回执为 complete，模板 39、43 项 completedChecks，Windows/Android/Web 三平台、工程身份与 Android 签名标记齐全；1.5.8 最终验收已刷新，不再使用模板 38 的旧回执。CodexMax 目标上下文追加本轮要求再次返回 `workflow record exceeded the bounded size`，本节保留原要求和核查事实。

## 最终验收完成并正式发布 1.5.7（2026-10-25 最新）

Windows 与 Android 真实验收均为 passed，`1.5.7+4051` 已正式发布：[nekobyran/flutter-design v1.5.7](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.7)；读回确认 `isDraft=false`、`isPrerelease=false`，7 个资产均为 uploaded 且大小与本地一致，`targetCommitish=53b2688`。真实验收证据以 `.tmp/goal-closeout-20261023/v157-final-runtime.json` 为准。

Windows Release（PID 223040）在 `WM_NCACTIVATE` 修复后重建：原生 Save As 正常取得前台，导出并解析 89 个组件、23 个插件、356 条规则；修改 1 条规则跨重启保留，恢复原文后二次导出 `editedRules=0`；窗口以 live handle 正常关闭 `exitCode=0`，对应 PID 无新增 WER 1000；CodexMax 按精确 handle 恢复前台，UI 锁与 IME 状态还原。

Android MuMu0（x86_64，Android 15，版本码 8051）portrait 五入口底栏与 landscape 80dp 同组 NavigationRail 均通过：选中态、返回与根返回正常，未出现桌面拖宽手柄；验收后已恢复旋转、隐藏窗口与前台窗口。

六门禁 `format/analyze/regression/windows/web/android` 全部 `exitCode=0`、`timeout=false`，回归 `+482: All tests passed!`；模板 38 为 317 个受管文件、373 个归档条目、`byteDrift=0`。`prepare_final157.py` 已实际跑通并生成 `release/flutter-design-1.5.7`：7 个附件、`release-notes.md`，Windows 包 115 个文件条目，`verification.json` 记录 `releaseStatus=attachments-prepared-not-published`；初始化回执已刷新为模板 38 / 482 项。正式 Release 已发布并读回验证，桌面最新快捷方式指向 `windows-final/flutter_design.exe`；源码本轮验收后未再改动。

下游传播现状（2026-10-25）：本地上游自动传播与两个真实 Neko 消费者已 PASS；Neko 基于最新远端 `c927b0a` 保留其余 464 个文件、仅人工整合 5 个接线文件后以普通 push 提交 `186e2f6` 到 `main`（非强推），本地 HEAD `231ba34` 与原 28 项 staged 保持未动，业务 worktree 未被替换。远端 web/Rust 现有 job 保留，默认按有效 `pubspec` / override 解析同一 canonical 来源，CI 将 FlutterDesign `main` checkout 到 `.flutter-design-upstream` 并显式传 `-FlutterDesignRoot`；`-App user/admin` 单端语义已审查修正并通过沙箱。新 CI run `40135698452` 的失败注解为“job was not started because recent account payments have failed or spending limit needs increased”，属账务阻碍而非编译失败，远端绿灯仍未取得。

### 当前版本与模板状态（2026-10-25）

已发布版本是 `1.5.7+4051`，对应模板 38（317 个受管文件、373 个归档条目），Release 读回为非草稿、非预发布。当前构建树已升到 `1.5.8+4052`、模板 39；模板 39 已传播到安装 Skill，`installed-upstream158.json` 记录 317 个受管文件、`byteDrift=0`，`propagation39.log` 含 `UPDATE_PROPAGATION_PASS`。1.5.8 六门禁均为 `exitCode=0`：format、analyze、483 项回归、Windows Release、Web Wasm 与三 ABI Android Release。Windows 1.5.8 实窗验收已通过：主从与设置页的右侧过拖条可见、松手回弹、返回重进恢复细条，正常关闭 `exitCode=0`，原前台与 UI 锁已恢复，证据为 `v158-windows-runtime.json`。Android 1.5.8 最终验收为 `environment-blocked`：MuMu0 启动超时，底层 `CoCreateInstance` 返回 `0x800705B4`，ADB 未就绪，本阶段未安装或启动 APK；MuMu0 已恢复关闭，其他运行实例及共享服务保留。该阻碍记录于 `v158-android-runtime.json`，Release 尚未发布。

移动横屏导航属于移动导航形态：使用竖屏底栏的同一组目的地，居中纵向排列，图标在上、文字在下。该导航独立于桌面侧栏，不出现桌面 header/actions 或拖宽手柄。1.5.7 真机截图 `.tmp/goal-closeout-20261023/android157-landscape-root.png` 的 UI XML 节点为 `[0,48][160,780]`，宽 160px 即 80dp，5 个入口，布局与上述一致。

2026-10-26 用户再次明确上述移动横屏要求。本轮核对公共源码、Skill assets 与空白模板的导航文件均为 60,792 字节且直接字节比较一致；正式发布对应提交 `53b2688` 已包含独立移动分支与 `groupAlignment: 0`。未改动的源码和测试沿用 `v158-final/regression.log` 中通过的移动平台判定、底栏转居中导航轨、短屏五入口滚动、桌面侧栏独立形态四项回归及完整 483 项结果；本轮取消了尚未启动的重复测试排队，没有新增运行通过声明。当前 MCP 查询也返回三种独立形态的公共契约。CodexMax goal context 写入仍因 `workflow record exceeded the bounded size` 失败，本节保留该明确要求与核查证据。

2026-10-27 移动横屏导航再次核对：用户要求保持独立移动侧栏，仅将竖屏底栏目的地居中纵向排列。公共源码、Skill assets、空白模板的导航文件均为 60,792 字节，直接字节比较一致。已直接查看 Android 1.5.8（versionCode 8052）真实截图 `.tmp/goal-closeout-20261023/android158-owned5-20261027/02-landscape-pages.png`：5 个入口图标在上、文字在下，纵向居中，无桌面标题、快捷操作或拖宽条；`v158-android-runtime.json` 记录旋转后保留选中页。正式 Release `v1.5.8` 已读回为非草稿、非预发布，包含三 ABI APK。本轮未改动导航源码或重新构建；CodexMax goal context 追加仍返回 `workflow record exceeded the bounded size`，在此保存当前明确要求与证据。

只读路由审查已结束：权威 `nav-motion-rebased` 导航没有需要补齐的缺口，主壳与两个演示都直接消费该 API；AppTheme 保留 `defaultTargetPlatform`，未强制桌面平台，Android 不会命中桌面集合。唯一构建入口是权威目录 `D:/vibecoding/project/flutter-design/verification/nav-motion-rebased`，两个 Neko 消费者已 path 指向它。

旧代码来源候选：根工作树 `D:/vibecoding/project/flutter-design` 的 HEAD `c2171a7` 落后 `origin/main` 94 个提交，导航仍按 `desktopNavigation || landscape` 选择桌面侧栏。直接在旧根运行 Flutter 会读取这套源码；根目录统一 command 入口已通过 ActiveSource 转向权威工作树。根工作树含其他线程改动，保留原状；新版验证使用权威目录与明确版本的产物。

CodexMax 总任务 context 写入再次返回 `workflow record exceeded the bounded size`；未直接修改任务 JSON，也未另造任务。本节作为过程记录，整体任务仍进行中。

2026-10-26 22:22 再次开机后，事件 6008 记录本次上次异常关机为当天 07:21；Kernel-Power 41 的 BugcheckCode 仍为 0，最新转储仍停留在 10 月 21 日，不能据此归因本次异常。早晨的 Neko Wasm 主题测试会话与进程已消失、退出码缺失，按中断而非通过处理。证据为 `.tmp/system-current-20261025/reboot-20261026-2222.json`。重启后原 MuMu2 与共享服务进程均已退出，Android 1.5.8 在变化后的环境重新开始单实例验收，正式结果仍以完成后的新报告为准。

重启后的 MuMu0 已实际恢复：`127.0.0.1:16384` 为 Android 15/API35/x86_64，`sys.boot_completed=1`；安装包 `cc.nekobyran.flutter_design` 读回 `versionName=1.5.8 / versionCode=8052`，冷启动 `Status=ok / TotalTime=738ms`。新的竖屏根目录、页面目录和紧凑主从详情截图/XML 位于 `.tmp/goal-closeout-20261023/android158-postreboot-20261026/`。移动横屏、surface 渐显和过拖回弹正在取证，尚未写入最终通过状态。

独立 KotlinDesign 已正式发布 [Showcase 1.0.4](https://github.com/nekobyran/kotlin-design-template/releases/tag/kotlin-design-showcase-v1.0.4)，源码提交 `7251bab`，README 发布状态提交 `e54fe37`。Release 为非草稿、非预发布，三个附件均 uploaded；APK 为 1,702,806 字节，含 45 份 canonical Skill 资产，MuMu0 的 23 项设备 UI 检查通过。Kotlin 的实现和发布继续由独立工程维护。

### Neko Web 首帧受控 A/B（2026-10-25）

本轮对两个真实 Neko 消费者执行新的受控 A/B：32 个有效样本，每个应用每臂 8 个；所有有效样本的 console error、HTTP error、failedRequest 均为 0。A 臂为 `ac451a3`，B 臂为 `9a1a837`；两臂共用 FlutterDesign `1.5.7+4051`（commit `53b2688`）、Flutter 3.47.7、Dart 3.13.5。

- user：A 中位 244.3ms，B 中位 242.2ms，配对中位差 -15.9ms，8 对中 5 对 B 更快，未达到判定门槛，结论为未证明存在差异。
- admin：A 中位 2115.0ms，B 中位 214.0ms，配对中位差 -1892.1ms（-89.5%），8/8 对 B 更快，判定通过。差异来源是 B 把 `controller.initialize()` 放到首帧之后，并让 admin 的 info 与 session 并行；A 在 `runApp` 前串行等待线上 `/api`。

这是独立的一轮受控 A/B，不与旧的 366.3/340.1ms 基线或作废的 FlutterDesign 1.3.3 结果混合。证据为 `ab-report.md` 与 `ab-summary.json`，位于 `D:/vibecoding/project/neko community/.tmp/goal-audit-20261025/ab/`。

### Neko user 当前主题候选（2026-10-26，尚未测得性能结论）

2026-10-27 续作：相同的四项主题行为用例在对照组与候选组 native runner 均已 4/4 通过，各自退出码 0；覆盖首次系统亮暗、系统/显式切换、主题色和玻璃开关变化，日志为实验 `runs/20261027-063804/test-control.log` 与 `test-candidate.log`。旧 controller PID 41100 已结束，其旧 Wasm 输出未保留退出码，未计为构建通过。新的两臂 Release Wasm 构建由 PID 52768 / 21540 的无界面后台执行器进入共享队列，本轮检查两者仍存活、命令退出回执尚未生成，未重复启动。构建位置和独立退出回执路径见 `logs/build-control-current.json`、`logs/build-candidate-current.json`。真实 Web A/B、最小源码整合与部署仍未完成。

Android 目标实例重新连接后，读回 8052 仍已安装，但其前台为其他应用，未发送输入、旋转或关闭指令；原有竖屏证据保留，横屏与转场最终验收仍未完成。`27-02-adb-landscape.png` 为 0 字节，不能作证；`27-01-landscape.png` 为全屏尺寸且内容未完成核查，也未计入通过。独立图像子代理因上下文上限失败，官方 Codex CLI 只读任务又返回配额超限，均未产出可用验收结论。

隔离实验 `theme-20261026` 使用当前 user 源码的同一快照；两臂只在 `lib/src/app.dart` 的主题构建方式上不同，公共包、FlutterDesign 1.5.7、pubspec 与 lock 均保持一致。主代理已捕获两臂离线依赖解析及静态分析的四项退出码 0，见 `dependency-analyze-results.json`；相同的四项主题行为测试覆盖初次系统亮暗、系统/显式切换、主题色和玻璃设置变化。Edge DDC 浏览器测试停在宿主加载，早晨 Wasm 测试随后因系统异常关机中断，均未记为通过。重启后改用独立 Chromium 验证测试宿主，Release Wasm 构建、真实首帧 A/B 与后续部署尚未完成。

`verified-prerequisites.json` 记录两臂源码与测试一致性；`remote-source-review.json` 比较了 115 个远端相关文件，目标 `app.dart` 与远端一致，但另有 14 个业务文件包含其他线程改动。候选成立后仅整合最小主题补丁到隔离发布源，保留真实工作树的 28 项既有暂存内容，不能直接部署整份 dirty 工作树。

独立 Chromium 复现了 Web widget 测试加载停滞，随后确认 Flutter SDK Windows 测试宿主的路径分隔符判断导致 SkWasm 静态资源 404；已有本地资源未缺失，源码与实际 HTTP/Dart 表达式复现见实验 `logs/skwasm-404-root-cause.json`。未修改 SDK，卡住的自有测试已停止，同一行为用例转由 native widget runner 执行；实际 Web Release 应用的 A/B 与健康检查仍是后续验收要求。另有只读线上回读 `production-header-readback-20261026.json`：API、用户与管理入口均 200，两端 MJS/Wasm 的 MIME 和 Brotli 正常；该检查不代表新的首帧优化或部署已经完成。

## 主从圆角、移动横屏导航与规则编辑追加目标（2026-10-24）

用户新增明确要求：所有横屏/桌面主从页面的右侧详情层，左上与左下均有圆角；移动端横屏使用独立于桌面侧栏的移动导航，将竖屏底栏同组目的地纵向排列并居中。原 Material Slider 在目录设为禁用，新增公共自有长胶囊滑条：小圆头位于轨道内部，小圈直接显示数值，保留离散节点。展示应用必须能查看并编辑所有组件与插件的使用规则，导出全部规则包交给代理更新默认规则。上述能力统一沉淀在公共 package/plugin，展示应用消费同一实现，并随已接通的上游依赖更新。

计划审查为 Modify：复用现有 Material 导航/输入与公共组件、官方语义和持久化边界，补齐具体缺口；组件规则继续由 MCP/CLI 查询返回，不能搬回根 Skill。实现、模板同步、编译与真实窗口验收尚待完成。1.5.7 之前的457项回归与现有产物仅对应追加改动前的源码，不冒充追加目标验收。正式发布同时受当前 coremessaging.dll 崩溃调查阻塞。CodexMax旧任务写入仍受 bounded-size 限制，本节保存新增目标，未直接修改任务JSON，整体目标保持进行中。

### 最终源码门禁与运行阻塞（2026-10-25，已由文首最终验收接续）

用户最新强调：移动横屏导航必须使用竖屏底栏同组目的地，按组内入口居中纵向排列；该导航独立于桌面侧栏，不能出现拖宽手柄。公共 `AppSlider`、组件/插件规则编辑、持久化、完整规则导出及上游传播目标继续纳入同一最终验收。

最终源码六门禁已完成：`.tmp/goal-closeout-20261023/v157-final/gates.json` 的 format、analyze、regression、windows、web、android 六项均为 `exitCode=0` 且 `timeout=false`；regression 日志末行为 `+482: All tests passed!`。Windows Release、Web Release 与三 ABI Android Release 均由上述门禁重新构建，Android 版本码为 5051 / 6051 / 8051；APK 签名与版本核对保留在 `prepare_final157.py` 的最终打包门禁中。

模板 38 已传播到安装 Skill：manifest 为 317 个受管文件，ZIP 为 373 个非目录条目；`installed-upstream157.json` 记录模板 38、317 个受管文件、`byteDrift=0`，`propagation38.log` 含 `UPDATE_PROPAGATION_PASS`，`downstream-final.json` 证明两个 Neko 消费者解析同一上游且 pub get / canonical analyze 均为 0。`refresh_receipt157.py` 与 `prepare_final157.py` 已升级为读取 482 项、317/373 模板计数和最终 runtime；在最终运行通过前，它们不会写模板 38 回执，也不会生成通过结论。

真实运行和正式发布仍为 pending：Windows 导出焦点问题已定位并修复，根因是公共 `plugin/window_chrome_host.cpp` 的 `WM_NCACTIVATE` 原返回 0 否决 owner 失活，导致 Save As 无法激活；最小修复只在自绘分支返回 TRUE，最小化仍走默认处理。Windows Release 已重建，规则导出解析、跨重启持久化与测试规则恢复的真实功能验收仍在进行中，不能据此判定通过；Android 真机/模拟器验收由另一子代理执行，尚无最终 1.5.7 运行报告。只有 Windows 与 Android 最终 runtime 均为 passed、前台恢复成功，并同时满足六门禁、482 项回归、317/373 模板证据时，才允许刷新 receipt 与继续 Release 打包。本节记录的 pending 状态已由文首最终验收段接续；下方同日早期进度中的 463 通过/13 失败、457 项和模板 37 内容保留为历史，不再代表当前结论。

### 追加目标集成进度（2026-10-25）

公共移动导航已分离：移动横屏为80dp居中NavigationRail，图标在上、文字在下，复用竖屏底栏目的地与选中状态，不出现桌面拖宽手柄；24项导航测试与17项关联测试通过。主从详情左上/左下圆角已由公共布局默认维护，65项相关测试通过。公共AppSlider已替代目录中的原生Slider选型，9项语义、拖动、键盘、像素、端点/RTL和大字测试通过。规则编辑器、持久化和完整导出已在公共package实现；展示仅嵌入。MCP批量查询已实际返回本轮组件及使用契约，旧Slider为enabled:false/replacedBy:AppSlider。

最终源码格式检查和全仓analyze均通过；两个真实Neko消费者pub get与canonical analyze退出0，package_config确认同一上游checkout及两个vendored WebView包。模板38传播/安装Skill、完整回归修复及最终Windows/Web/Android构建仍在进行。第一轮完整回归463通过、13失败，已分派定位目录窄屏溢出、测试导航定位、规则页异步生命周期、模板归档与多页头断言；不能将旧457测试或旧1.5.7二进制视为本轮最终交付。

Windows退出崩溃已由dump定位到WebView DLL detach释放静态composition资源；公共vendor修复已通过Debug构建与两次正常关闭（均exit0、对应PID无新增Application1000），最终Release仍待验收。所有验证遵守共享低内存构建队列，未结束其他任务的构建或聊天进程。CodexMax旧任务仍受bounded-size写入上限限制，本文件保存过程证据，未直接改任务JSON；系统/API/Kotlin历史目标继续开放。

## 真实下游自动继承追加验收（2026-10-24）

用户要求展示应用只消费公共 package/plugin，并让上游组件更新真正传递到下游。`INSTRUCTION.md` 已有此约束，原文保持不变。本轮复核确认：本地 path 指向同一个源码目录时，下游下一次编译或重新加载直接读取上游；模板源码副本仅在执行统一更新命令时同步。已有 dependency 解析到另一份目录时报告 fork，不能视为已经接通当前上游。计划审查结论为 Modify：保留官方 Pub path 与既有 ownership 更新机制，修正 NeedsBaseline 误报成功，并接通实际客户端，避免另造同步服务。

实际 NekoCommunity 两客户端仍引用工程内 1.2.5 复制快照，未自动继承当前 1.5.6。迁移前发现旧公共会话行的头像、尾部状态、滑动/菜单动作，以及通用内容/密码输入弹窗在上游缺失；这些是当前业务正在使用的能力。公共组件已补齐，两个客户端现已解析到同一份上游 path，并通过 canonical analyze；构建入口按真实依赖选择源，旧快照及其未提交内容保留。当前 1.5.7+4051 的 format、analyze、457 项完整回归、Windows Release、Web Wasm 和模板37传播均已通过。Android 已由官方 Flutter runner（PID 166560，exit 0）重建三个 split APK，版本码 5051/6051/8051，签名与公开证书直接字节一致；7 个附件已准备但未上传。模板37含113个受管文件、166个归档条目，源/asset/template与安装Skill字节漂移为0；MCP中英文批量查询新API已通过。Windows 1.5.7 首次启动的四列目录、双语组件名、导航与材质背景视觉审查、4 个 Web 文件当前构建字节、原 ChatGPT 精确前台恢复和 UI 锁释放证据真实；该进程随后在 20:26:25 以 Application 1000、coremessaging.dll、0xc0000005 崩溃，正式1.5.7 Release 与窗口验收仍待 native 根因查明。

## 桌面自动适配与上游传播目标（2026-10-24）

用户以 Codex 与 Luma UI Lab 同屏截图指出文字偏大、侧栏项目过疏，并强调 `INSTRUCTION.md`：展示应用仅为公共插件/组件/模板的使用壳，能力必须可由下游直接引用和更新。此要求已落实到公共 `AppDesktopDensity`、`AppTheme.create`、导航/会话侧栏和 `AppResponsiveGridDensity`，展示目录只消费平台密度结果。桌面普通文字 13/18、辅助 12/16、单行导航最小 28dp，系统大字扩高；保留引擎 DPI、非线性文字缩放和移动触控布局。开源归因已写入 README（VS Code、fluent_ui、Flutter 和 Dart Pub）。

旧 `Update-FlutterDesign` 入口只更新 package 依赖，没有调用受管模板更新器。本轮将同一入口接到既有 ownership/fork 更新器。真实 consumer 验证通过：公开 `dart run flutter_design:flutter_design_update` 能定位上游；path 上游 v1→v2 后，下游不再次 pub get 即读到 v2；旧受管文件更新为当前源，业务自定义保留为 fork。package 变更在下次构建/重新加载生效；模板副本经统一更新入口传播，已发布二进制仍需重建发布。

当前 1.5.6+4050 已通过 format、analyze、443 项完整回归及 Windows Release、Web Wasm、三 ABI Android Release。APK 签名有效且证书与公开锚点直接字节一致。模板36含113个受管文件、166个归档条目，禁入项和字节漂移为零；当前 Codex 安装 Skill 同步36。125% DPI 实窗已验证纯标题单工程侧栏、唯一返回、返回目录与波浪容量；Windows 验证后精确恢复原前台并释放锁。MuMu0 安装8050、冷启动1268ms，竖横屏目录与独立页面自动返回通过；旋转设置已恢复。测试过程中另一个 Activity 接管模拟器，未继续向该 Activity 发输入；其他 MuMu 实例未操作。证据为 `release/flutter-design-1.5.6/verification.json`。

发布状态：已正式发布 [FlutterDesign 1.5.6](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.6)，源码 `0ee7a3a` 已推主线，三 ABI APK、Windows/Web 包、模板36、manifest 与 verification 共7个附件均为 uploaded，Release 非草稿、非预发布。固定桌面快捷方式已指向1.5.6，新客户端进程已启动并保持运行；随包服务的首页、bootstrap、JS与Wasm均与当前构建直接字节一致。此次最后启动前的活动窗口标题为空，无法可靠确认恢复该窗口；此前125% DPI实窗验收阶段已精确恢复原前台。独立 Kotlin 1.0.4 已通过 canonical Release、11单测、7项fixture、lint零错误和证书连续性；MuMu0安装与598ms冷启动通过，极端比例运行检查在其他Activity接管后停止，仍待补齐。Flutter不再要求同步Kotlin。系统/API历史目标保持进行中。

CodexMax 原任务 `task-20260927234808-8500` 新增目标写入仍返回 `workflow record exceeded the bounded size`；本节保存目标与关键进度，未直接改写任务JSON或丢弃历史。整体任务未关闭。

## Android 交付与新增组件目标（2026-10-23，1.5.5+4049）

1.5.5 三个 ABI 的 Android Release 已构建，版本码分别为 5049 / 6049 / 8049；APK 签名有效，签名证书与仓库公开证书直接字节一致。根工程和空白模板采用 AGP 8.13.2，解决稳定版 `flutter_inappwebview` 仍引用 AGP 9 已删除 ProGuard API 的构建失败。R8 和原 Release 签名保持启用，上游依据见 README。

format、analyze、413 项完整回归、Windows Release、Web Release Wasm 和 Android `:app:assembleRelease` 均通过。最初根级 `assembleRelease` 在额外的 `integration_test` 模块离线解析动态依赖时失败，应用模块自身已完成；后续应用目标单独构建成功。模板 34 含 112 个受管文件、165 个归档条目，字节漂移与禁入项为零。证据为 `release/flutter-design-1.5.5/verification.json`，正式发布入口为 [v1.5.5](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.5)。Android 1.5.5 已在 MuMu0 安装，冷启动 992ms，横屏目录与竖屏设置页真实截图正常；安装版本码 8049。已回到原启动器并恢复旋转设置，MuMu1 未操作。WebView 原生业务未纳入这次启动检查。三个 ABI APK、Windows/Web 包、模板、manifest 与 verification JSON 共 7 个附件均已确认上传到非草稿、非预发布的正式 Release。

新增用户目标继续进行：容量显示复用公共波浪进度组件的形状和动画；工程/聊天侧栏提供无简介、纯标题的单项目模式并采用桌面紧凑尺寸；所有非主页面的独立页面通过公共组件自动显示返回按钮。2026-10-23 已定位 Luma UI Lab 窗口，但窗口激活失败且截图被搜索窗口遮挡，不能视为侧栏视觉验收通过。这些新增组件要求不计入 1.5.5 已交付功能。

Kotlin 继续由独立工程维护。其 1.0.4 构建与测试已通过，实际 1:6 窄主栏仍发现页头说明挤占列表的问题，需修复并补齐两端比例及返回验收后再发布；整体系统/API 与历史目标继续保持各自状态。

## 完整目标复核与详情材质修正（2026-10-23，1.5.4+48）

已正式发布：[FlutterDesign 1.5.4](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.4)。源码已推送主线；Windows/Web 包、模板 33、验证 JSON、两张详情截图、比例条松手截图和当前 Neko 启动原始审计 JSON 共 7 个附件上传完成。Kotlin 的独立展示工程仍在初始化验证中，不计为本轮已完成。

逐项复核原始目标发现两处默认材质遗漏：上下文侧栏主从的右侧详情，以及聊天/工程侧栏的宽屏和紧凑详情路由仍会透出亚克力。公共组件现改为不透明 `ColorScheme.surface`，根背景、标题栏和导航继续共享材质，显式业务颜色参数保持受控。模板 33 已同步 112 个受管文件和 165 个归档条目，字节漂移与禁入项均为零。

比例条实现未改；新增真实手势几何断言，直接验证 20% 越界阻尼、正负 24dp 限幅、逐帧弹簧回位和回页清零，10 项比例条测试通过。侧栏主从 12 项、会话侧栏 10 项定向测试通过；最终 413 项完整回归、analyze、规范入口 Windows Release 和 Web Release Wasm 构建通过。

真实 Windows 1.5.4+48 在 125% DPI 下检查了上下文侧栏主从与聊天侧栏：详情面为不透明主题 surface，导航保留亚克力；比例条实际拖动后缩回细柄。截图为 `output/material-154-sidebar-detail-20261023.png`、`material-154-conversation-20261023.png` 和 `material-154-ratio-released-20261023.png`。已按窗口句柄核对测试进程身份，完成后恢复原 `lanzou_library_shell` 前台并释放锁，新版保持最小化运行。固定桌面快捷方式指向 `release/flutter-design-1.5.4/windows/flutter_design.exe`；当前 Codex Skill 和 MCP 批量查询均为模板 33 / 1.5.4+48。

NekoCommunity 当前线上版本已重新实测：两端 index、bootstrap、mjs、应用 Wasm 与 Skwasm 共 10 项响应字节和本地最新构建完全一致。以这些相同 Release Wasm 文件各运行 3 个冷 Edge 会话，真实 Flutter 首帧中位数用户端 219.79ms、管理端 179.48ms，相比原始给定 366.3/340.1ms 基线下降 40.00%/47.23%。13 个公网入口、资源与 API 检查全部 200；CSP、COOP/COEP、mjs MIME 和 Wasm Brotli 正常，真实页面零浏览器错误。公网单样本首帧约 49.79/13.32 秒，下载耗时仍是独立风险，不与本地基线混算。证据在 NekoCommunity `verification/goal-audit-20261023/`，该项目文档已更新；本轮未改变生产服务或凭据，也未覆盖并发业务改动。

原始目标里的旧版号、裸 Tag、校验摘要和 Flutter/Kotlin 双向同步要求已被后续明确要求替代：持续交付当前正式 Release，Kotlin 独立工程保持独立，材质范围采用后续更严格的内容表面不透明规则。

## 1.5.3+47 桌面字号与留白修正（2026-10-23）

已正式发布：[FlutterDesign 1.5.3](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.3)，源码已推送主线，Windows 包、标准模板 32、验证 JSON 和原生窗口截图四个附件上传完成，非草稿、非预发布。

用户追加指出桌面文字仍偏大、内容过密，要求直接依据桌面字号与 DPI 规范。已检查 Microsoft Windows Typography、DPI and device-independent pixels、Content layout and spacing，以及开源 `bdlukaa/fluent_ui` 的 Typography。当前应用文字偏好读回为 1.0；原生 runner 声明 `PerMonitorV2`，系统 DPI 不在 Dart 中再次乘到字号上。

公共主题的 Windows 字体改为 Segoe UI / Microsoft YaHei UI；正文与辅助文字保留 14/20、12/16 有效像素，紧凑 pane 标题改为 18/24，常规/强调字重为 400/600，并明确各角色行高。桌面卡片内边距 10→16dp，卡片高度 136→152dp、最小宽度 220→240dp，目录外边距和卡片间距为 16dp；设置页增加顶部与分组留白。手机触控布局保持原有策略，系统大字与应用字号偏好继续独立合成。

模板 32 已同步：112 个受管文件、165 个归档条目，字节漂移与禁入项均为 0，当前 Codex 安装的 Skill 同步完成。最终完整回归 409 项、公共消费者 9 项及 analyze 通过；Windows Release、Web Wasm/JS 构建通过。独立关键代码审查及 22 项补充定向测试未发现阻断问题。首轮旧目录测试强制五列的失败已前向修正为四列可读宽度与留白检查。

真实 Windows Release 1.5.3+47 已在 DPI=120（125%）下检查控件目录、标准页面目录和设置页二；三张窗口截图为 `output/desktop-typography-{release,pages,settings}-20261023.png`，文字与按钮正常，标题与页面共用背景。Web 另有 DPR=1/1.25/1.5 三档渲染截图与零浏览器错误记录；这些是浏览器 DPR 检查，不代表原生 Windows 三档实测。固定桌面快捷方式已指向 `release/flutter-design-1.5.3/windows/flutter_design.exe`，客户端保留运行。窗口验收后尝试恢复前台时系统停在任务切换器，随后桌面锁由其他任务取得；原前台恢复未确认。

本轮只交付 Windows/Web/模板，Android 触控策略由回归测试覆盖，未重新构建或运行 Android。实现位于实际启动源 `verification/nav-motion-rebased` 的公共 package；新工程使用模板 32 和 `AppTheme.create` 自动获得桌面排版，根部 `AppTextScale` 仅合成系统文字缩放与应用偏好，业务页面不复制 DPI 缩放。开源依据：[fluent_ui Typography](https://github.com/bdlukaa/fluent_ui/blob/master/lib/src/styles/typography.dart)、[Windows Typography](https://learn.microsoft.com/windows/apps/design/signature-experiences/typography)、[DPI 与逻辑像素](https://learn.microsoft.com/windows/win32/learnwin32/dpi-and-device-independent-pixels)。完整证据目录为 `.tmp/desktop-type-ramp-20261022/`，交付汇总为 `release/flutter-design-1.5.3/verification.json`。

另：NekoCommunity 线上复验发现 API 502，生产服务因默认管理员凭据拒绝启动。经用户明确授权，以隔离本机端口调用既有管理 API 更新随机密码，未直接写数据库；新密码仅保存在服务器 root 专用 0600 文件，其他设置与社区用户数据一致。恢复后生产服务 active，公网 health/info/session 均 200，两端真实浏览器页面无 HTTP/控制台/未处理错误。证据位于 NekoCommunity 的 `verification/startup-audit-20261022/`；公网 Wasm 下载仍有明显波动，不与本地基线混算。

## 1.5.2+46 构建与验收（2026-10-22）

已正式发布：[FlutterDesign 1.5.2](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.2)。对应源码已推送主线；Windows 包、模板 31、汇总验证、原生 WebView 报告和密度截图五个附件均已上传，Release 为非草稿、非预发布。

当前 Codex 已安装的 FlutterDesign Skill 同步为 1.5.2+46 / 模板 31：112 个受管源文件及 165 个归档条目逐字节一致，已展开到本地模板目录。桌面锁自然释放后，前台为用户正在使用的任务切换器，未再次抢占；最新客户端保留运行。主任务流记录约 16MB，目标状态更新成功，较长 process context 追加被容量门禁拒绝；交付细节以本文和正式附件为准。

本轮已完成桌面内容密度和标准内置 Web 页面的公共 package 实现。合并远端主线后完整 409 项 Flutter 回归通过；静态分析无问题，独立公共消费者 7 项密度测试、模板资产校验和 Windows Profile WebView 集成测试通过。Windows Release 与 Web Wasm/JS 已构建成功，桌面固定快捷方式指向 `release/flutter-design-1.5.2/windows/flutter_design.exe`。

125% DPI 真实 Windows Release 窗口已检查控件目录、标准页面目录与设置页二；截图分别为 `output/desktop-density-release-20261022.png`、`output/desktop-density-pages-20261022.png` 和 `output/desktop-density-settings-20261022.png`。正文仍为 14/20，分类栏基准 40dp，目录卡片 136dp；文字缩放用例覆盖 1.75 倍目录与 2 倍分类栏。标题与页面共用根背景。

WebView 集成报告为 `build/web_page_native_windows.json`：初始和重排后的 document 请求均为 4，增长为 0，两个原生引擎句柄身份保持一致。地址提交使用 Flutter 文本输入协议；此记录不代表物理 IME 验收。Windows 导航拦截空回调取消问题及标签重排导致实例重建问题已前向修复。

标准模板 31 含 112 个受管文件和 165 个归档条目。MCP 一次查询 `AppTheme`、`AppTextScale`、`AppCategoryBar`、`AppResponsiveGrid` 返回版本 1.5.2+46、公共导入和对应要求；新工程通过该模板及公共主题/组件获得桌面规则，业务页面不复制缩放实现。独立 Windows 包包含对应 Web 构建，本地展示服务的首页、bootstrap、JS 和 Wasm 均返回 200，长度与构建文件一致。本轮交付 Windows/Web/模板，Android 原生 WebView 和物理 IME 未重新实机验收。

汇总证据和产物位于 `release/flutter-design-1.5.2/`；既有系统/API、玻璃导航性能及其他历史目标继续按各自验证状态跟踪。

## 追加目标：桌面内容密度自动适配（2026-10-21）

用户要求对照当前 Codex 窗口调整桌面内容密度。实际窗口截图为 `output/codex-density-reference-20261021.png`，原生 DPI 为 120（125%）；侧栏行距约 38 物理像素，对应约 30 逻辑像素。现有 Flutter 主题已启用 `VisualDensity.compact`，但按钮、输入框、菜单及部分标准页面仍有手机尺寸和较大留白，须由公共桌面主题与组件统一收紧。正文可读性、系统非线性文字缩放及移动触控尺寸继续分别验证。

2026-10-22 实施：公共主题采用桌面 32dp 控件和 14/20 正文、12/16 辅助文字；公共分类栏从固定 52dp 改为桌面基准 40dp，并按真实标签排版高度为大字号扩高；标准设置页统一收紧内容边距和分组间距。桌面双语目录卡片从 188dp 改为 136dp，以顶部图标、标题和入口箭头合并重复操作行，中文、英文 API 名和说明继续展示。相同 1200×900 测试视口能完整显示 30 张卡片；1.75 倍文字通过无溢出检查。

此轮还修复公共 `AppResponsiveGrid.scaleWithText` 在字号变化时以旧卡片尺寸绘制新大文字的中间帧溢出：字号变化立即应用对应几何，普通窗口重排继续动画。桌面和移动端由公共平台分类自动选择；DPI、系统非线性文字缩放与应用文字偏好分别处理。开源依据为 BSD-3-Clause 的 [bdlukaa/fluent_ui](https://github.com/bdlukaa/fluent_ui) 字体角色和 [flutter/flutter](https://github.com/flutter/flutter) 的 Material `VisualDensity` 与排版约束，已在 README 记载。模板 31 的 112 个受管文件、165 个归档条目通过同步校验；本轮最终构建与实窗结果见后续记录。

## 新增目标：标准内置 Web 页面（2026-10-21）

新增公共 `AppWebPage`，展示应用只组合公共 API。移动端顶部功能栏依次提供后退、前进、主页、刷新，居中的网站图标与标题，以及收藏和功能菜单；URL 地址栏放在底部。桌面端顶部为可新增、关闭、拖拽重排的标签栏，标签显示网站图标和标题；下面是带导航、收藏与菜单的 URL 地址栏。

真实网页内核复用 Apache-2.0 开源项目 `pichillilorenzo/flutter_inappwebview` 的稳定版 6.1.5；标签状态复用已有 `AppTabbedWorkspaceController`。旧 `FdDraggableTabStrip` 位于历史工作区 package，目前的控制器仍在，标签 UI 需恢复为可复用公共组件。Windows 需要 WebView2 Runtime；Android 需要网络权限；Web 使用 iframe，受网站嵌入和同源政策限制。

本节记录实施目标。功能、模板传播、原生运行与正式发布须以随后验证结果为准，当前不宣称已交付。

## 当前 Codex MCP 安装验证（2026-10-18）

当前用户级 Codex 配置已注册并启用 `flutterdesign` STDIO 服务，复用本工程的 `tool/flutter_design_mcp_server.dart` 与 D 盘 Flutter/Dart SDK。使用官方 `codex mcp add` 安装，`codex mcp get flutterdesign --json` 读回正常；既有其他配置在重复注册前后保持一致。

实际协议验证：MCP 2.2.0 初始化约 344ms，发现 22 个工具，其中 14 个来自官方 Dart/Flutter MCP。一次调用查询 `AppAdaptiveNavigationBar`、`AppLiquidGlassPage` 和中文“响应式卡片网格”，返回公共导入、使用要求、平台契约及基本技能文本。Toolkit、Devtools、Maestro、Marionette 四个可选上游尚无本地可执行文件，不计为已安装能力。

当前 UI 修复正在准备 1.5.2+46 / 模板 31；最终实窗材质与性能验收、稳定构建和正式 Release 完成前，不把这批 UI 改动写为已发布。配置位置为用户级 `.codex/config.toml`；此安装不需要新增网络端口或登录凭据。

## 模板 30 追加验证（2026-10-17）

公共 FastStart 和 AppWindowsShell 的 Web 布局视口修复已完成本轮验证：10 项相关 Flutter 测试、2 项 Dart VM 资产测试、静态分析及独立输出的 Release Wasm/JS 构建全部通过。Flutter 3.47.7 与官方最新正式 stable 标签一致。

当前构建在真实无界面浏览器中验证桌面侧栏、双语组件目录、Tab/Enter 导航；手机原生双指缩放到约 3.34 倍后 Host/Flutter View 保持 360×732。单指滚动 Flutter 列表时网页滚动为 0。模拟 300px 键盘遮挡后，编辑器仍保留同一 DOM、焦点、文本和 Enter 输入；这不代表物理 IME 验收。

标准模板 30 包含 105 个受管文件、158 个 ZIP 条目，逐字节检查通过；独立解压消费者的 Wasm 构建和原生缩放/平移证据保留。本轮正式交付 Web 和模板，不包含新 Windows EXE 或 Android APK。Kotlin Design 由独立工程维护，完全退出 Flutter 验证门禁。

本轮完整报告随正式 Release 的 `verification-flutter30-20261017.json` 提供。历史全量执行有 357 个用例通过，运行期间生成器源码/测试曾变化，后续相关补测通过；不声称单次全量全部通过。Neko 最新部署、整机黑屏及 API 限流等总体任务仍在进行。

## 2026-10-17 工程边界

Kotlin Design 独立维护于 `D:/vibecoding/project/kotlin-design-template/skill-package/kotlin-app-design`，不由 FlutterDesign 管理，也不再与 FlutterDesign 双向同步。本文只描述 FlutterDesign、Flutter 标准模板、MCP 与 Skill；此前 Kotlin 正式 Release 仅作为历史交付事实保留。

## 本轮 Kotlin 拆分完成（2026-10-17）

本轮已完成 Kotlin 资产从 FlutterDesign 的拆分。独立工程为 `D:/vibecoding/project/kotlin-design-template`，可复用 Skill 位于 `skill-package/kotlin-app-design` 并自包含 32 个组件及其规则、资产和本地查询 CLI。

本次 source-scoped 交付只包含 Kotlin 独立源码拆分；Web 布局视口与标准模板 30 仍为本地待另行交付内容，不在本次提交或发布范围内。

- 组件查询：`pwsh -NoProfile -File D:/vibecoding/project/kotlin-design-template/skill-package/kotlin-app-design/scripts/query_components.ps1 NAME...`。
- 原有 Kotlin 与 Flutter 同步规则、FlutterDesign parity 门禁及旧 parity 命令已撤销；Kotlin 构建和验证只读取 K 工程自身内容。
- 分类栏拖动回归证据已迁到 `D:/vibecoding/project/kotlin-design-template/verification/category-drag-20261016`，包含 red/green JUnit、fixture 结果、日志和命令取消记录。
- 独立源码与 Skill 已正式发布：[KotlinDesign independent project (2026-10-17)](https://github.com/nekobyran/kotlin-design-template/releases/tag/kotlin-design-independent-20261017)，源码 `8d36261`；Flutter 拆分源码已推送 `1390143`。独立包包含 56 个源文件，与本地源码逐字节一致；原 Showcase 1.0.3 APK 保留。
- 查询、Skill 结构与源码保全检查通过。2026-10-17 补验：Gradle 9.1.0 的资源合并成功，45 个资源文件逐字节一致，11 个测试文件全部排除；工程默认 wrapper 9.3.1 仍在 settings.gradle.kts 解析时报 `Settings_gradle.<init>` NoSuchMethodError，新缓存未消除错误，未降级 wrapper。GitHub CI 因账户付款或支出上限问题未启动 runner。正式 Kotlin Release 已补充本轮报告和日志；没有新 APK、完整 lint 或物理设备验收结论。

## 当前修复：Web 布局视口（2026-10-16）

当前交付基线为 **1.5.1+45 / 标准模板 30 / MCP 2.2.0**。模板 29 先前只确认浏览器缩放倍率和基本输入，未验证放大后的画布尺寸与合成画面；该证据不足以认定留白问题已解决。本轮按实际渲染重新修复和验收。

- **Web 根因与修复**：Flutter 默认全页尺寸跟随 `visualViewport`，浏览器放大后画布再次缩小。公共 FastStart 改用 Flutter 官方 `initializeEngine({hostElement})`，让画布由 `100vw × 100dvh` 布局容器承载；HTML/body 保持完整尺寸，viewport 参数沿用 Flutter 官方可访问配置。原生输入宿主同样声明 `touch-action: pinch-zoom`，单指事件由 Flutter 接收。共享 `AppWindowsShell` 的 Web adapter 合并键盘遮挡与引擎 inset，取较大值，保持 Navigator、焦点和编辑状态。
- **实际 Web 验收**：当前客户端已重启为 PID 48044；2026-10-17 续作时旧 PID 35216 已不存在。服务 [http://127.0.0.1:18765/](http://127.0.0.1:18765/) 的首页、bootstrap、JS、MJS、Wasm 与 version.json 六个资源均返回 200 且字节一致，MIME 正确；此前 62 个资源的一致性记录保留为历史证据。手机双指从 1× 到 3.3398×，Host/Flutter view 始终为 360×732；合成截图可读，单指实际滚动 Flutter 列表，页面滚动为 0。桌面 UA 的侧栏、中文/英文组件名和 Tab/Enter 打开卡片通过，控制台 0 errors、2 warnings。
- **新工程与模板**：模板 30 的 105 个受管文件、158 个归档条目与 ownership 内容逐字节一致；已安装 Skill 同步。实际解压消费者独立构建 Wasm，出现 Ready；原生双指缩放及双指平移后，放大文字/图标清晰，画布尺寸不变，控制台 0 errors。模板使用公共启动器和共享壳；已有工程运行 `dart run flutter_design:flutter_design_web_faststart --project-root .`，并在 `MaterialApp.builder` 接入公共 `AppWindowsShell` 后重新构建 Web。主题、统一根背景和 Windows 原生材质继续由公共 package/plugin 接线。
- **键盘与测试证据**：模拟 300px visualViewport 遮挡时，编辑区域从 527px 收至 300px，画布仍高 732px；恢复后保留同一 DOM 输入节点、焦点、文本和 Enter 编辑，横竖屏往返保持状态。物理 IME 尚未测试。新增真实 Scaffold 避让与 inset 合并测试；冻结源码后 11 项定向测试通过，最终 3 项生成器测试、Dart VM 两项资产/归档检查通过，analyze 0 issues。早先全量运行记录为 357 项通过，生成器失败发生于运行期间源码变更，另外三项目录用例随后补测通过；不能将该次运行记为单次全量 361 项全绿。纯 IO 校验改用官方 `package:test`，断言不变；保留原失败日志。
Windows 当前 Debug 使用项目规范入口构建成功。桌面锁自然释放后，两个隐藏测试实例均报告实际 Flutter 首帧，普通 WM_CLOSE 两次均 exit 0；前台保持，桌面锁已解除。现有原生 Release 继续保留 `57e7d18` 的二进制身份，Web 资源和模板源码身份按本次正式附件记录。

本轮证据位于 `.tmp/web-host-20261016/`，图像位于 `output/playwright/web-host-20261016/`。整机黑屏/异常重启、API 额度与限流、未明确原名的“内容条”仍按原任务保留。未进行固件、重启或安全设置变更。


## 项目
本地项目：D:\vibecoding\project\flutter-design


## 当前修复：Web 布局视口（2026-10-16）

当前交付基线为 **1.5.1+45 / 标准模板 30 / MCP 2.2.0**。模板 29 先前只确认浏览器缩放倍率和基本输入，未验证放大后的画布尺寸与合成画面；该证据不足以认定留白问题已解决。本轮按实际渲染重新修复和验收。

- **Web 根因与修复**：Flutter 默认全页尺寸跟随 `visualViewport`，浏览器放大后画布再次缩小。公共 FastStart 改用 Flutter 官方 `initializeEngine({hostElement})`，让画布由 `100vw × 100dvh` 布局容器承载；HTML/body 保持完整尺寸，viewport 参数沿用 Flutter 官方可访问配置。原生输入宿主同样声明 `touch-action: pinch-zoom`，单指事件由 Flutter 接收。共享 `AppWindowsShell` 的 Web adapter 合并键盘遮挡与引擎 inset，取较大值，保持 Navigator、焦点和编辑状态。
- **实际 Web 验收**：当前客户端已重启为 PID 48044；2026-10-17 续作时旧 PID 35216 已不存在。服务 [http://127.0.0.1:18765/](http://127.0.0.1:18765/) 的首页、bootstrap、JS、MJS、Wasm 与 version.json 六个资源均返回 200 且字节一致，MIME 正确；此前 62 个资源的一致性记录保留为历史证据。手机双指从 1× 到 3.3398×，Host/Flutter view 始终为 360×732；合成截图可读，单指实际滚动 Flutter 列表，页面滚动为 0。桌面 UA 的侧栏、中文/英文组件名和 Tab/Enter 打开卡片通过，控制台 0 errors、2 warnings。
- **新工程与模板**：模板 30 的 105 个受管文件、158 个归档条目与 ownership 内容逐字节一致；已安装 Skill 同步。实际解压消费者独立构建 Wasm，出现 Ready；原生双指缩放及双指平移后，放大文字/图标清晰，画布尺寸不变，控制台 0 errors。模板使用公共启动器和共享壳；已有工程运行 `dart run flutter_design:flutter_design_web_faststart --project-root .`，并在 `MaterialApp.builder` 接入公共 `AppWindowsShell` 后重新构建 Web。主题、统一根背景和 Windows 原生材质继续由公共 package/plugin 接线。
- **键盘与测试证据**：模拟 300px visualViewport 遮挡时，编辑区域从 527px 收至 300px，画布仍高 732px；恢复后保留同一 DOM 输入节点、焦点、文本和 Enter 编辑，横竖屏往返保持状态。物理 IME 尚未测试。新增真实 Scaffold 避让与 inset 合并测试；冻结源码后 11 项定向测试通过，最终 3 项生成器测试、Dart VM 两项资产/归档检查通过，analyze 0 issues。早先全量运行记录为 357 项通过，生成器失败发生于运行期间源码变更，另外三项目录用例随后补测通过；不能将该次运行记为单次全量 361 项全绿。纯 IO 校验改用官方 `package:test`，断言不变；保留原失败日志。
Windows 当前 Debug 使用项目规范入口构建成功。桌面锁自然释放后，两个隐藏测试实例均报告实际 Flutter 首帧，普通 WM_CLOSE 两次均 exit 0；前台保持，桌面锁已解除。现有原生 Release 继续保留 `57e7d18` 的二进制身份，Web 资源和模板源码身份按本次正式附件记录。

本轮证据位于 `.tmp/web-host-20261016/`，图像位于 `output/playwright/web-host-20261016/`。整机黑屏/异常重启、API 额度与限流、未明确原名的“内容条”仍按原任务保留。未进行固件、重启或安全设置变更。

本轮发布前源码基线为 `3bbf666`，2026-10-14 23:38 fetch 后与远端 main 为 0/0；它已包含 v1.5.0 正式交付与后续证据。当前交付目标更新为 **1.5.1+45 / 模板 30 / MCP 2.2.0**，本版包含公共 Windows 插件退出修复，本次补齐公共 Web 缩放与模板 Web 引导。主项目本地 main 有其他线程的 staged / unstaged 修改，不能通过 reset、clean、stash 或覆盖整树消除差异。本地启动脚本的 `command/flutter-design-active-source.json` 指向交付树；MCP 启动时显式指定 `-ProjectRoot`。

## 标准设置页面 2 逐项验收（2026-10-16）

**分类设置页及“页面”目录入口共 7 条要求已验收通过。** 当前正式 Web v1.5.1（源码 `c8703f6`）中，一级分类切换正常，宽屏保存/恢复默认固定在分类栏右侧；600px 窄屏改用带中文语义的图标按钮。修改外观与动效值后，保存触发提示；恢复默认先显示公共 Material 确认弹窗，取消保留修改，确认后恢复外观和动效默认值。分区标题采用主题 primary 强调色，正文没有分割线，页头与页面背景统一。

展示入口通过公共 `AppSettingsPage`、`AppSettingsCategory`、`AppSettingsSection` 实现，仅持有业务字段及回调。该入口位于“页面”目录，卡片同时显示中文与英文 API 名。保存契约由业务回调承担，本次没有将提示等同于磁盘持久化。

4 个公共依赖文件与技能资产、模板源码、已安装技能、正式模板 ZIP、正式 package ZIP 的 **20 项字节比较全部一致**，manifest 29 管理路径正确。组件、演示和测试源码相对正式 v1.5.0 基线未变，沿用当前 **359 项回归（含 4 项设置组件用例）**的实际通过记录。

本轮证据：`.tmp/requirements-current-20261016/settings-verification.json`、`settings-parity.json`、`settings-interactions.json`、`settings-restored.json`；截图：`output/playwright/settings-contract-20261016/`。本轮实际运行范围为桌面 UA Web 的宽窄布局；原生 Windows、Android 与 MuMu 未重新操作。测试浏览器及本地服务已关闭，初始化回执保持模板 29。

## 移动底栏与侧边栏旋转验收（2026-10-16）

**该项已通过真实浏览器验收。** 当前正式 v1.5.1 Web Wasm（源码 `c8703f6`）在同一移动 UA 会话中完成 480×900 → 900×500 → 480×900：底栏可见地斜向旋转，侧栏同步展开；返回竖屏时反向旋转并收回侧栏。36 张原生合成帧保留了完整往返，产品动画速度保持原值。

“规则”导航及用户主动选中的“手势”子标签、正文在往返后保持。三个端点均只有一个 Flutter 视图；横屏导航的可访问角色是 button，选中状态按截图确认。控制台 0 errors、保留 2 项既有 warnings。该证据覆盖浏览器移动模拟环境，物理 Android 与 GPU 性能未在本轮测试。

实现继续由公共 `AppAdaptiveNavigationBar` 提供，展示应用只消费组件。代码、测试、原生二进制和模板未变，沿用此前 359 项回归结果；模板 29 的有效回执保持原样。仅关闭任务流目标 `goal-44468-1791023297210479500`，其他目标继续保留。

本地证据：`.tmp/navigation-orientation-20261016/verification.json`、`runtime.json`、`semantics.json`；截图：`output/playwright/navigation-orientation-20261016/`。本轮浏览器验收未操作用户桌面或 MuMu。

## 模板 29 历史记录与验收更正（2026-10-16）

该轮只确认倍率和基本输入；缩放后留白的验收由上方模板 30 的画布及合成截图证据替代。下文保留当时交付经过。

当前交付增量为 **1.5.1+45 / 模板 29**。公共 FastStart 生成器统一覆盖 `html`、`body`、`flutter-view` 与 `flt-semantics` 的 `touch-action: none`，恢复浏览器原生双指缩放。Flutter 引擎的可访问 viewport 保留，单指继续交给 Flutter；没有 JavaScript 手势拦截或语义节点排除。

- **遗漏原因**：旧工作区存在缩放覆盖，交付线却没有；恢复审查曾将这项差异归为模板冲突，插件说明页仍标为已内置。本次逐项审查剩余 7 处 Dart 差异，恢复这一真实缺口，保留新版 Slider Overlay、Web Focus、原生打开方式惰性初始化与插件路径。当前两树没有仅存于一方的 Dart 文件，不能据此关闭尚未识别原名的“内容条”目标。
- **新工程自动接入**：模板现在实际包含 `web/index.html` 和 `web/flutter_bootstrap.js`，由 manifest 与 ownership 管理；102 个受管文件、155 个 ZIP 条目字节及集合一致，已安装技能也同步到 29。新工程使用模板即带修复；已有 FlutterDesign 依赖工程可执行 `dart run flutter_design:flutter_design_web_faststart --project-root .` 后重新构建 Web。Material 颜色、统一根背景、标题栏与导航材质仍由公共主题、共享壳及原生插件提供，弹窗、按钮和独立详情面保持不透明。
- **最终验证**：完整 359 项回归通过；语义补充修正后，3 项生成器用例及 2 项归档用例分别通过，最终 format 无变化、analyze 0 issues。两次组合归档测试宿主曾提前结束，失败日志保留；根因尚未确认。展示应用与解压模板均实际构建 Wasm 并渲染 Flutter 首帧，手机双指均从 1.0× 放大至约 3.34×；启用语义后的单指滑动移动 Flutter 列表，浏览器页面没有平移；Tab / Enter 可激活聚焦卡片。桌面 UA 保持侧栏与紧凑排版，中文及英文 API 名可见，控制台 0 errors、保留 2 项既有 warnings。语义激活使用引擎占位元素中心 click 事件，不等同于物理 TalkBack / VoiceOver 验收。
- **桌面与剩余范围**：等待独占锁自然释放后，实际 1.5.1+45 窗口确认导航延伸到顶端、设置详情圆角及比例条拖后松手缩回细条，客户端已最小化。自动恢复原前台曾被 Windows 任务切换界面阻挡；后续只读观察已是 MuMu 前台，保持该新状态。原生二进制和 Flutter 源码未变，沿用对应正式构建证据；整机黑屏、API 额度/限流及未识别的“内容条”继续保持未闭环。

完整本地证据：`.tmp/web-zoom-20261016/verification.json`；图像：`output/playwright/web-zoom-20261016/` 与 `output/desktop-v151-*.png`。正式附件中的验证 JSON 记录最新 Web/模板源码提交与各产物身份，原生二进制来源继续是 `57e7d18`。

## 前轮初始化验证（2026-10-16，模板 28）

交付树的项目回执已在真实复验后从模板 8 更新至 **模板 28 / Windows、Android、Web / 20 项完成检查**。当前正式 SDK 为 `D:/vibecoding/sdk/flutter` 的 **Flutter 3.47.7 stable / Dart 3.13.5**，本地 revision 与官方 GitHub stable 分支及 3.47.7 标签一致；旁边的 3.47.5 是保留的旧 SDK。

- 当前 `dart format --output=none`、`flutter analyze` 和完整 **359 个测试**全部通过。模板 28 的 **100 个受管文件、153 个 ZIP 条目**字节及集合一致，无私有签名文件或已完成项目回执。
- Windows Debug 当前构建通过，依据 Flutter VM 的真实“首帧已栅格化”信号验收，两轮首帧约 5.625 / 7.031 秒，普通关窗均 exit 0。早期在原生窗口创建后固定 3 秒关窗的尝试曾超时；后续测试等待实际页面就绪，关窗的 20 秒上限保持原值。
- Web Release Wasm 已在独立目录重新构建为 **1.5.1+45**。真实无界面 Edge 中，桌面 UA 呈现左侧导航和紧凑排版，手机 UA 呈现底部导航和触控排版，均出现实际 Flutter 视图、中文和英文名称，控制台 0 errors。手机 UA 的 host platform 仍是 Win32，导航按 UA 切换。截图位于 `output/playwright/current-init-20261016/`。本地服务当前为单线程 Wasm，保留多线程隔离和 Noto fallback 的两项警告；截图中的中文正常显示。
- Android 项目身份与当前 Release keystore / 公开 X.509 证书直接字节连续性核对通过，未改写私有材料。Dart、Android、Web 和测试源码相对 v1.5.0 无差异，仅包版本与 Windows 插件版本变更，Android 三 ABI Release 沿用正式 v1.5.0 证据；本轮未重新构建 Android。

完整记录：`.tmp/current-init-20261016/verification.json`。`.flutter-app-design-init.json` 是本地项目回执，继续从源码包和标准模板中排除。CodexMax 的父项目身份通过正式 `workflow paths` 入口刷新，托管工作树沿用该工作区身份。测试浏览器和临时本地宿主均已关闭，前台保持，锁释放。

新工程先物化标准模板，再以公共 `AppTheme`、共享窗口壳、`WindowChrome` 和原生插件接线 Material 颜色与唯一根材质层；标题与主背景共用根层，导航按公共材质策略绘制，弹窗、按钮和独立详情表面保持不透明。业务页消费公共 API，模板更新器按 ownership 传播上游文件并保留 fork。真实项目身份、专用签名与适用验证完成后才写项目回执。

## 独立发布包与消费者关窗补验（2026-10-16）

Windows 发布 ZIP 已补齐 EXE 同级 `web/`，共 38 个原生文件与 62 个 Web 文件，28,958,105 字节。原生文件与既有 v1.5.1 包逐字节一致；Web 已通过上面的当前初始化验证重建为 v1.5.1+45，并与归档逐字节一致。原生二进制来源仍为 `57e7d18`，Web 构建源码为 `054435a`，打包及组件查询契约源码为 `3fcf122`。正式入口每次重新生成 ZIP，避免复用遗漏资源的旧包。

从解压目录实际启动两次，每次由该进程监听的本地服务返回首页、`/settings`、bootstrap、mjs、wasm 和 version.json，响应均为 200、内容与解压文件一致，Wasm MIME 为 `application/wasm`。仅放在解压包 `web/` 的临时标记也能读取，确认实际使用 EXE 旁目录。两次普通关窗均 exit 0，前台保持，桌面锁释放。当前包证据：`.tmp/current-init-20261016/portable-current-web.json`、`.tmp/current-init-20261016/portable-current-web-runtime.json`；额外浏览器宿主也已正常关闭。首次复用 v1.5.0 Web 的验收仍保留在旧记录中。

`community_admin` 与 `community_user` 的现有 Release EXE 各补验两次普通关窗，四次均 exit 0，使用已传播的正式原生 DLL，前台保持且锁已释放。验证按单核、低优先级顺序运行；启动前 CPU 三样本为 36.28% / 46.28% / 48.44%，内存 64%。证据：`.tmp/neko-flutter-design-dtor-forward-20261015/consumer-runtime-close-20261016.json`。此证据覆盖原生退出路径；业务源码未重新构建。

组件查询 `AppWebShowcaseServer` 现在返回 `web/portable-showcase` 要求：Windows 随包包含完整 Web 运行资源，并从解压目录验收。源码 ZIP 同步该查询数据及 README，其余条目内容保持原样；仓库的打包工具通过仓库入口调用。

### DSH 目录误报修复（2026-10-16）

[guard v1.0.18](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.18) 已正式发布，源码 `3f8480f`。旧检查只认独立 `- image`，把实际 `input: [text, image]` 误报为缺失并反复记录 FIX；新检测同时支持 `input` / `inputModalities` 的 block/flow 列表，并精确区分输入、输出及无关嵌套字段。15 个真实函数夹具和干净源码 ZIP 夹具均通过；当前配置另作只读核对，两条图片输入均为 OK。现有计划任务每分钟启动新 Apply 进程，源码更新自然生效；未重启守卫或网关，未改写 profile，未调用受限模型。此修复覆盖目录误报，Go 生成额度与复杂任务超时仍单独跟踪。

## 最新目标（2026-10-14）

本节更新早期目标，历史版本的运行截图只证明其对应二进制。正式发布状态与本轮最终证据在本节末更新。

| 目标 | 当前实现与验证边界 |
| --- | --- |
| 桌面全局文字 | 应用偏好与系统非线性 TextScaler 合成一次，不乘 DPR；官方 shared_preferences 存储，根作用域覆盖导航、菜单、弹窗与通知；移动端保留系统文字语义。 |
| 桌面页面与侧栏 | 标准主从、设置、聊天/工程侧栏、上下文侧栏与页面头共享桌面导航宽度及紧凑几何；从页保持不透明与桌面圆角，实际比例继续支持 1:6～6:1。 |
| 可复用组合动画 | 公共 AppMotionEffects / AppMotionEffectController / AppMotionValues / AppMotionDamping 提供三种阻尼、渐隐、位移、圆角、缩放、旋转；从当前值与速度重定向，保持同一 child/state，减少动态效果直接收敛。 |
| 无缝动画 | 沿用 AppSeamlessCard 与 AppCardMorphRevealTransition 的几何交接；组合绘制动效不再建立第二套卡片形变引擎。 |
| Skill 与查询 | 组件使用条目从 Skill 根及分区迁到 components/component_requirements.json 与查询资料；77 个中英文条目、查询数据保留 Flutter 平台契约与 Web 规则。MCP/CLI 共用一个 pure Dart provider，空 names 列表发现、非空批量查询，未知名称明确报错。 |
| 展示核心 | FlutterDesignShowcaseApp 与 runFlutterDesignShowcase 为公共核心入口；main 仅调用公共 bootstrap。组件目录显示中文及真实英文 API 名，共享查询名称数据；依赖工程正确加载包内规则资源。 |

### 查询方式

MCP 一次查询多个名称：

```json
{"name":"flutter_design.components","arguments":{"names":["组合动效","AppResponsiveGrid","无缝卡片"]}}
```

已依赖 FlutterDesign 的工程：

```bash
dart run flutter_design:flutter_design_components AppMotionEffects AppResponsiveGrid
```

每个查询结果包含 chineseName、englishName、usage、requirements、publicImport、sourcePath 与 platforms。initialize.instructions 和 tools/list 的组件工具描述携带 canonical 基本技能文本；查询结果也返回 basicSkillText 与 basicRequirements。Skill 负责初始化及一般架构/性能/可访问性策略，组件具体要求由查询维护。

### 新建工程如何自动解决基础问题

标准模板 29 通过 manifest 复制受管理公共实现、插件与启动接线，原生插件由 pub get 的官方依赖图注册。Material surface 层级采用共享主题及系统动态色；底层背景、导航材质与不透明内容表面由根壳和主题共同划分。标题背景与所属页面延伸到窗口顶端，交互内容消费一次安全区。文字偏好在原生首帧前加载，在 Web 首帧后加载；桌面几何与字号分离。模板更新器按内容基线前向更新受管文件，业务修改保留为 fork，不能把模板 baseline 当真实工程完成回执。模板 28 同步公共原生插件的销毁顺序修复，关闭窗口不再向已断开的引擎 messenger 注销 handler。

### 本轮验证进度

**正式发布已完成：** [FlutterDesign v1.5.0](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.0)，源提交 `e1aa7f3` 已推到 main，正式 Release 非 draft、非 prerelease。10 个附件包含 Windows/Web/三个 Android ABI、公共 package、模板 27、转交文档和逐项验证报告。后续仅文档状态提交不改变该二进制来源。

源码及二进制验收已完成，正式目标为 v1.5.0。359 项根回归已执行：358 项在全量运行通过，唯一模板所有权断言在文档同步期间遇到字节基线变化，重新同步后由 canonical CLI 单独复验 2/2 通过；同时独立检查 100 个受管文件、60 个镜像、153 个 ZIP entry 与所有权内容，漂移为零。源码及解压 ZIP 的独立消费者均通过分析、公共动效/展示资源/文字/组件测试，真实解压包能运行批量 CLI 查询，独立模板分析及 10/10 测试通过。

Windows Release 实际检查了三种阻尼及组合属性目标、双语目录、统一页面头背景、桌面设置形态、80/100/150% 文字和重启保留 150%，最后恢复 100%；首次验收发现演示消费者固定初始宽度覆盖公共默认，已前向改为仅记住用户调整并重建。窗口极宽时默认宽度仍受 1:6 的实际比例下限约束。原前台 LanzouYOU 已恢复，新 FlutterDesign 客户端留在后台运行。窗口内的其他程序错误弹窗只临时最小化，完成后原样恢复，没有替它处理系统故障。

Android 三种 ABI Release、Windows Release、Web Wasm 均已重建成功。MuMu 0（127.0.0.1:16384）安装/启动及双语目录检查使用新版 1.5.0；最终 arm64 包读回 versionCode=6044（build-number=4044 加 ABI 偏移），同签名覆盖安装成功。该实例随后被并发蓝奏任务切换到其他应用，因此本轮不声称已完成 Android 动效页独占运行验收；其 780×1688、density=320、rotation=0 没有改变，其他模拟器与真机未操作。旧 Android v1.4.1 截图不计入本轮新动效证据。

CodexMax 已存在的 flutterdesign 注册项已更新为交付树的显式 ProjectRoot 和 D 盘 PowerShell。真实挂载服务列出 22 个聚合工具，工具列表带基本技能文本，批量查询返回 1.5.0+44 的三条目标记录及 53/23/9 条相应要求，isError=false。源码与稳定产物在正式 Release 中交付；Windows 黑屏和 API 限流目标仍独立保留。

### 续轮状态核对（2026-10-14 07:00）

- 真实 GitHub Release 再次读回：v1.5.0 非 draft、非 prerelease，源提交为 `e1aa7f3`，10 个附件全部 uploaded。三项桌面文字、桌面页面形态及组合动效/查询目标已通过带原目标文本的 context 更新，并读回 `completed`。此前只传 `--context-status` 的调用属于读取操作，即使返回 `ok=true` 也没有改状态；以后写后必须读回目标状态。整个 Windows / API 目标仍为 current。
- 用户已授权向「打开 CodexMax 窗口登录」任务协调约两分钟桌面验收。授权到达时此前验收已经完成、前台和桌面锁均已恢复，因此没有发送过时的暂停请求；授权仅限该任务的相关协调。
- 本轮再次读取真实 Application Error 1000：FlutterDesign 在 10-13 23:52 与 10-14 02:24、CodexMax 在 10-14 01:39 与 01:50 发生 `flutter_windows.dll / c0000005`，偏移分别为 `0x1551f` 与 `0x1552f`。对应完整用户态转储实际存在于主项目 `build/crashes/`，需匹配模块来源并分析异常栈，不能用窗口验收截图排除这些崩溃，也不能据此直接归因为整机黑屏。07:00 附近的进程读回未见两应用；此前“留在后台运行”只描述当时验收结束状态。
- 对 10-13 20:12 之后的事件作实际时间及 provider 筛选，本轮没有查到新增 Kernel-Power、volmgr、Display 或 WHEA 事件。Explorer 从 18:12 持续运行，内核转储配置仍为 2；没有新的实际内核转储。这些观察不能证明系统故障已根治，也没有触发蓝屏、重启或固件写入。
- NekoCommunity 独立启动目标已有真实 Flutter 首帧报告及正式 v0.1.14 Release，本轮重新确认源码提交是远端 main 祖先；线上 `/community/`、`/123456/` 及四个 JS/Wasm 资源返回 200，`.mjs` 为 JavaScript MIME，两个 Wasm 为 `application/wasm` 且原始响应头 `Content-Encoding: br`。匿名启动的三样本本地中位数为 216.66/192.83ms，仅与提供的 366.3/340.1ms 本地基线比较，不把 WAN、HTML FCP 或新功能分支算进该证据。

后续按当前服务状态复验原生工具协议与生成链。昨日 Gemini 的 Retry-After 预计已于今天 12:29 到期，不能继续把旧冷却记录当作当前失败原因；使用已发布验证器执行有界请求，首个 429 后停止该模型后续生成。

### v1.5.1 Windows 原生退出修复与续轮核对（2026-10-14 23:38）

实际用户态转储 `flutter_design.exe.29252.dmp` 证明最新交付树的 Windows Release 在正常退出路径调用了 `FlutterDesktopMessengerSetCallback+0x26`，异常为 `c0000005`、读地址 `0x1e8`，下一帧来自公共 `flutter_design_windows_plugin`。Flutter 官方引擎析构先断开 messenger，随后销毁注册器持有的插件；原 `WindowChromeHost` 析构仍调用两次 `SetMethodCallHandler(nullptr)`，触发失效 messenger 访问。修复按官方插件的注册器所有权逻辑，保留 `Detach()` 对原生窗口钩子与资源的释放，将消息 handler 的销毁留给引擎。没有修改 Flutter SDK、关闭无障碍或改变运行中材质行为。

- 已正式发布 [FlutterDesign v1.5.1](https://github.com/nekobyran/flutter-design/releases/tag/v1.5.1)：源码 `57e7d18` 已推到 main，Release 非 draft、非 prerelease；原始 6 个附件与本轮新增的启动截图共 7 项，均已读回 `uploaded`。根 package 为 `1.5.1+45`、Windows 插件 `1.5.1`、模板 `28`；MCP 仍为 `2.2.0`，77 个双语组件及批量使用要求保留。
- Windows Release 构建通过（57.6 秒），EXE 实际 FileVersion 为 `1.5.1+45`。源码与解压 ZIP 的独立消费者通过，公共 Windows 宿主与 package parity 测试 4/4 通过。最终两次真实 `WM_CLOSE` 的退出码均为 0，原前台句柄与验收后句柄相同，桌面锁已释放。模板 100 个受管文件、153 个归档项目及内容所有权核对无漂移。
- 本次仅改 Windows 插件销毁及传播元数据，Android 和 Web 的实现未变。没有新建这些平台的 v1.5.1 二进制，其正式 v1.5.0 产物仍保持原版本；也未声称独立 ZIP 消费者的 Windows EXE 已编译。
- 22:01:13 的启动记录上一次 07:32:11 关机异常，Kernel-Power 41 的 BugcheckCode 为 0、所有参数为 0；不能据此断言新的 `0x101`。22:01:29 的 User32 1074 明确记录 TrustedInstaller 发起计划内系统升级重启，当前开机时间为 22:01:49。没有找到本次新的内核或用户态转储。两条 Application 1000 的 provider 是 `CodexSandboxService.OpenAI.Codex`，匿名 Data 内容为沙箱服务运行，属于服务记录，不能当作 Application Error 崩溃。
- Gemini 本轮使用已发布的 SSE 验证器执行一次有界完整调用，普通、思考、工具调用、工具回传均 HTTP 200 / `response.completed`，思考事件可见，函数实际发出并完成回传，失败数为 0。报告为 `D:\vibecoding\project\codex-cockpit-guard\verification\gateway\current-routing-audit-20261014-2346\gemini-current-sse.json`；昨日冷却不能继续当作当前失败原因。44 子代理当前真实返回 `402 insufficient_balance`，55 子代理仍 `429 Too Many Requests`，先前一次重试未恢复；其供应商额度和原生工具链未闭环。整机黑屏目标也保持未完成。早上留下的客户端已随重启消失，恢复新版后应另记录当前 PID 与窗口状态。
- 安装中的 Flutter Skill 已从真实模板 27 基线前向更新到 28，插件及模板补丁已传播；100 个受管文件、153 个归档项目和所有权内容的最终核对零漂移。生成的插件头仅有行尾差异，经内容相同验证后对齐安装模板，交付树原有该文件的 dirty 状态未改。用户主项目的 public plugin 与资产镜像仅修改同一个析构函数；其模板 13 是包含其他线程改动的本地 fork，保留原元数据及自定义，不冒称整树已升级到 28。新工程入口使用安装 Skill、权威交付树或本次模板 28 归档。用户指定的主项目同名转交文档同步最新目标与证据，保留其历史段落。
- 10-15 用户选择等待桌面锁自然释放。本轮在空闲间隙启动最新客户端，PID `10620`、实际 EXE `1.5.1+45`，窗口标题为 `Luma UI Lab`，继续留在后台运行。初次验收脚本在 Dart 更新窗口标题前取名，后续自动置前也受外部错误弹窗影响；这些失败及遮挡截图已保留，不计入有效视觉证据。最终仅将目标窗口临时置顶并保持原前台，取得无遮挡截图并实际审阅：主窗口正常绘制、中英文组件目录可见、标题区和底层背景连续，内容卡片保持独立实体表面。原前台句柄 `197592`、原置顶属性和桌面锁均已恢复。当前有效证据为 `.tmp/windows-engine-current-20261014/client-visible-20261015.json` 与对应 PNG；本次是主窗口验收，未扩展为全部页面的新交互回归。

### 本地备用入口与双 Go 账号当前证据（2026-10-15 01:00）

当前 Cockpit 的 OpenCode 配置为官方 Go 地址 `https://opencode.ai/zen/go/v1`，保留两个不同的 key；DSH 桌面凭据库内两个 Go 引用均与这两个 key 直接比较一致。官方两次只读用量请求均返回 200，两个账号的月额度都为 100% / `rate-limited`；重置时间分别是 2026-11-02 18:59、2026-10-27 22:37（北京时间）。没有第三个未使用的 Go key。因此不能靠在已有两个 key 间轮换恢复 Go 生成。旧 SDK profile 各只含一个 Go 引用，当前 DSH 桌面与 web 入口未运行；未据这些静态文件冒认所有 profile 的模型显示已恢复，也未覆盖它们的自定义。

另发现当前本地备用提供商配置使用 HTTPS 连接 `127.0.0.1:8317`，而 PID `14032` 的真实 CLIProxyAPI 配置明确为 `tls.enable=false`。HTTPS 请求在模型发现前发生 SSL 错误；使用同一个 key 访问该端口的 HTTP 接口立即返回 200 和 11 个模型。已按该提供商稳定 id 仅将 `baseUrl` 协议改为 HTTP，读回证明全部其他提供商数据及 key 保留，服务未重启、未关闭证书验证。

修正后的备用入口使用它实际支持的 `gemini-3.8-flash-high` 完成一次完整生成验证：普通、思考、工具调用及工具回传均 HTTP 200 / `response.completed`，失败数 0。该入口未列出 DeepSeek，未向它发送不支持的 DeepSeek 生成。证据为 `local-spare-protocol-fixed-20261015.json`、`spare-current-20261015.json`、`local-spare-gemini-sse-20261015.json` 与 `go-usage-current-20261015.json`，均在本轮证据目录，未包含凭据。

直接依赖主项目路径的公共消费者另实测 5/5 通过，覆盖展示核心资源、组合动效、文字与 Windows 公共壳；第一次 `--no-pub` 遇到缺少消费者自己的 package_config，依赖物化后通过，未修改 Flutter SDK。主项目自定义模板 13 与其本地修改继续保留；这个消费者检查不扩大为主项目完整构建通过。

### 双 Go 目录修复与重启后状态（2026-10-15 23:00）

本轮将脚本与实际 profile 分开检查后确认：`dsh-suite.patch.yml` 已有两个 Go 和本地 Gemini，但当前 desktop profile 缺 `opencode`，官方 Web 合成树没有这三路 provider 覆盖。已复用官方 DeepSeek Harness 的 llm-pi-ai provider patch 契约，仅补缺失声明。desktop 补第一路 Go，web 补脚本已有三路；原有 provider、插件、权限、其他文本及凭据保持不变，第二次 apply 和重启后预览均无新增修改。旧 SDK 的自定义 profile 未覆盖。

修复已正式交付 [guard v1.0.17](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.17)，源码 `1d1b64d` 已推 master，两个附件均 `uploaded`，Release 非 draft、非 prerelease。`fix-dsh-go-profiles.py` 默认预览，`--apply` 才写入；对应 README 已按最新用户规则记录 [官方开源参考](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/llm/llm-pi-ai/README.md)。这不是新的 FlutterDesign 二进制版本。

- 官方 Web 配置合成 exit 0；用修复后的 Web provider patch 启动真实 ACP 会话，模型目录返回 `opencode`、`opencode-go` 两个 `deepseek-v4.1-flash` 和 `google/gemini-3.8-flash-high`。随后在真实 DSH 桌面模型选择器看到两个 Go 条目和 Gemini，没有改变原会话的模型选择。完整诊断截图含原会话内容并受另一个程序错误弹窗局部遮挡，只保留本地，不作为公开 Release 截图。桌面 profile 的 CLI dump 被 Electron 专属管理限制拒绝，不能把这个拒绝写成 provider 编译失败。
- 23:06 官方只读 usage 再次返回 200：两个 Go 凭据仍不同、均匹配 Cockpit 保存的两个 key，月额度都为 100% / `rate-limited`，重置时间未变。目录恢复与生成恢复分别记录；本次目录验证未向两个 Go 入口发送生成请求。
- 今晚新开机时间为 22:45:36。22:44 的 Kernel-Power 41 参数为 BugcheckCode 0，随后 22:44:34 与 22:45:20 的 User32 1074 均记录 TrustedInstaller 发起计划内系统升级重启。没有新内核转储，原 CrashDumpEnabled 2 与 D 盘转储路径仍在，BIOS 日期仍为 2022-12-06；本任务未执行刷写或重启。这些事实不能关闭历史 `0x101` 和黑屏目标。
- 新发现 05:07 的 `community_admin.exe.47244.dmp`：异常栈同样落在 `FlutterDesktopMessengerSetCallback+0x26` 的空 messenger 访问，下一帧为公共 Windows 插件。转储中插件构建时间为 04:11:56，而当前磁盘插件构建时间为 09:54:14，已是不同构建；不能据旧转储宣称当前消费者二进制仍复现，也不能据时间差宣称已解决。该用户态退出异常与整机故障分别追踪。
- 桌面锁已按用户偏好自然取得并释放，原前台句柄 `198086` 已恢复。凌晨旧 PID 随重启消失；随后记录的 FlutterDesign 为 PID `35216`、版本 `1.5.1+45`、标题 `Luma UI Lab`，该进程已在 2026-10-17 续作时不存在；当前客户端重启为 PID `48044`，前台保持。当前启动读回不替代此前对应版本的视觉和关闭路径证据。

目录修复公开证据见 guard 的 `verification/gateway/dsh-profile-routing-20261015.json`；当前系统事件、新转储栈与 usage 均在 FlutterDesign 的 `.tmp/windows-engine-current-20261014/` 中。API 实际生成、供应商额度、原生工具协议和整机根因仍按各自证据继续推进。

可交付附件目录为 `release/flutter-design-1.5.1/`：Windows x64、公共 package、模板 28、manifest、验证 JSON 与本文。证据在 `.tmp/windows-engine-current-20261014/`，包括异常栈、构建、独立消费者、根测试、前台恢复及本次事件记录。发布源提交与附件状态以 GitHub 正式回读为准。

### 原生工具回传与消费者修复核对（2026-10-16）

DSH 自身的 `google-generative-ai` / `v1beta` 适配器完成一次带工具的真实往返：`google/gemini-3.8-flash-high` 调用 `read` 读取本任务新建的标记文件，`tool/result` 含标记，`stopReason=end_turn`、答案精确匹配，耗时 15,487ms，共 23 个事件、仅 1 次 `tool/call` 且属于本任务。主线程用同一多帧 Zstd 逻辑独立复核唯一会话，`primaryReview=true`；脱敏元数据见 `.tmp/api-current-20261014-2335/google-tool-root-review.json`。

- guard 目录修复已正式交付 v1.0.17（源码 `1d1b64d`、证据提交 `ecec96d`），两个附件 uploaded、Release 非 draft 非 prerelease，README 记录 DSH 官方开源参考。修复只补 desktop 缺失的第一路 Go 与 web 缺失的三路声明，凭据与既有 provider 未改，官方 web 合成 exit 0、桌面模型选择器读到对应条目。公开证据为 `D:/vibecoding/project/codex-cockpit-guard/verification/gateway/dsh-profile-routing-20261015.json`。
- 两个 Go 账号 23:06 的官方只读用量仍为 HTTP 200、月窗口 100% / `rate-limited`，重置时间为 UTC `2026-11-02T10:59:17Z` 与 `2026-10-27T14:37:36Z`。本轮未向 Go 发送生成，不记生成恢复。
- `native_artifact44` 一次 `tier_limit_exceeded`（membership 并发上限 11/10，重置 UTC `2026-10-15T16:50:30Z`），收缩并发后重试成功。
- 消费者普通副本（非 junction）`neko community/project/community-flutter/packages/flutter_design`（`1.2.5+30`）只对析构函数做最小前向修复，`window_chrome_host.cpp` 与已发布上游同为 21,760 字节且逐字节一致。`native_artifact44` 直接复用正式 v1.5.1 稳定 DLL：三处 `flutter_windows.dll` 逐字节全等，新旧插件 1 个注册导出与全部导入（含 20 个 flutter 入口）一致、依赖文件齐备；`community_admin` 与 `community_user` 两个 runner/Release 插件由 146,944 字节换为 146,432 字节并与正式源 DLL 相同，部署仅替换两个 app 的原生插件 DLL，其余产物未动，未编译，也未改 Dart / 版本 / 业务资源。10-16 已补验两个消费者各两次普通关窗，四次均 exit 0，前台保持且锁释放。证据在 `.tmp/neko-flutter-design-dtor-forward-20261015/`：`consumer-forward-report.json`、`released-dll-reuse.json`。
- 两个消费者实际关窗 runtime QA 已通过：`community_admin` / `community_user` 各两次普通 WM_CLOSE 均 exit 0，顺序单核运行，前台保持且锁释放。证据：`.tmp/neko-flutter-design-dtor-forward-20261015/consumer-runtime-close-20261016.json`。
- 10-15 22:44:01 Kernel-Power 41 的 BugcheckCode 为 0，22:44:34 与 22:45:20 两次 User32 1074 为 TrustedInstaller 计划升级重启，22:45:36 干净启动；无新内核转储，BIOS 日期仍为 2022-12-06，本任务未刷写或重启。44 的资源读回为内存提交约 60%、CPU 持续 100%；`git.exe` / `git-remote-https.exe` 的 `0xC0000142` popup 多次出现仍未归因，10-16 最小诊断中两树各一次 `--version` exit 0、两 helper 无参数走 usage exit 1，Popup 26 计数不变，本上下文未复现，静态导入也不支持缺 DLL 或跨树解析成因，触发条件未定。整机黑屏目标未闭环；`0x101` 的 `P1=0xa` 是看门狗 tick 间隔，挂起处理器索引在 `P4`，日志静默不界定宕机时刻。

### 开源归属补齐（2026-10-16）

按最新用户要求，README.md 在原有说明后追加真实开源归属；INSTRUCTION.md 保持原文。液态玻璃导航参考 [1wc10086/Han1mePlus](https://github.com/1wc10086/Han1mePlus)（AGPL-3.0）的集成路线，实际复用独立依赖 [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)（MIT，本工程固定 `1.11.0`，Han1mePlus 声明 `^0.27.0`；适配层委托 `GlassPage` / `GlassTabBar.bottom`）。README 已移除 Kotlin 专属上游，独立 Kotlin 工程入口单独列在项目边界处。详见 `docs/liquid-glass-upstream.md`。本次仅文档更改，v1.5.1 二进制不变。

## 早期转交记录

以下内容保留此前工作历史，当前状态以上方最新目标为准。

## 项目
本地项目：D:\vibecoding\project\flutter-design

本次已验证并发布的源码工作树：`D:\vibecoding\project\flutter-design\verification\nav-motion-rebased`。以下相对路径和复验命令均以此工作树为基准。用户指定的主项目同名文档同步保留。

远端 `main` 已包含 Flutter v1.4.1 的基础交付提交 `5c2b945` 和对应文档提交 `ed4150f`。本次修订以 `ed4150f` 为源码基线；后续文档提交不改变 v1.4.1 二进制的身份。主项目本地 `main` 仍停在较早提交且有其他线程的 staged / unstaged 修改，不能直接把它当成发布源码，也不能通过 reset、clean、stash 或覆盖整树来消除差异。本地启动脚本的 `command/flutter-design-active-source.json` 指向交付树；该指针不随发布归档分发，MCP 启动时应显式指定 `-ProjectRoot`。

## 本次目标与验收状态（2026-10-13）

- 已完成 MCP 的 Tools、Resources、ResourceTemplates、消费者 Roots 聚合，以及 components / reference_links / doctor 三个直接查询工具。
- 已完成 Skill 选型规则减重，索引现有 50 个组件（新增官方滑块的公共语义宿主）；根文件维持英文、13 个规范分区和 6144 字节上限。
- 已完成官方 Dart 的真实运行时资源验收：实际 Flutter 应用连接 DTD 后，从统一 MCP 列出资源并读回真实内容；协议夹具与真实运行证据分别记录。
- 已完成模板 25 本地交付 ZIP 的独立消费者验证：334 个文件逐字节一致，实际解压后完成依赖解析、分析、插件来源核对与公共组件测试；Windows 原生能力通过传递插件依赖自动注册，消费者无需复制 runner 桥。
- 已将安装中的 Flutter Skill 同步到 50 个组件、模板 25：82 个受管文件零漂移，模板 ZIP 135 项；仅传播已确认的上游改动，旧 runner 桥已迁入插件。
- FlutterDesign **v1.4.1 已正式发布**，版本 `1.4.1+43`，11 个原始运行与源码交付附件均为 uploaded；不是 draft 或 prerelease。本文另作为后续转交附件提供，不改变原始二进制验收范围。发布地址：https://github.com/nekobyran/flutter-design/releases/tag/v1.4.1 。当前证据表有 26 个门项，均记录 PASS；具体范围和限制以对应报告为准，不能扩展为整机问题或完整读屏验收。
- 本次转交文档目标包含：准确交代已交付状态、下游复用方式、初始化机制、真实验证范围以及接手步骤。Windows 黑屏 / 任务栏消失和 API Reconnecting 作为独立未完成目标保留，不随 FlutterDesign 发布而关闭。

保留 README.md 原有说明；按最新用户要求追加真实开源归属。INSTRUCTION.md 保持原文。核心约束：
- FlutterDesign 是本地可复用的 package / plugin / CLI / MCP / Skill 集合。
- 展示应用是 FlutterDesign 公共核心入口；实际视觉与交互消费同一可复用组件，其他工程可直接引用完整入口。
- 能做 package 的优先 package；否则才用 plugin / CLI / MCP。
- 所有能力必须本地运行，不依赖云端运行时。
- 不覆盖其他并发线程修改，只允许 forward edit。

## 当前 FlutterDesign MCP 状态
项目级 MCP：flutterdesign
入口：command\Invoke-FlutterDesignMcp.ps1
服务端：tool\flutter_design_mcp_server.dart
自动化测试：command\Test-FlutterDesignMcp.ps1
版本：FlutterDesign MCP 2.2.0（批量组件与基本技能发现已通过真实协议夹具；配置单一来源 command\flutter-design-mcp-upstreams.json）

已验证核心能力：
- MCP initialize 正常，协商 Tools、Resources（含 ResourceTemplates）与 Roots 能力。
- 本地自有核心工具 8：
  - `flutter_design.execute`：执行自动化契约命令。
  - `flutter_design.capabilities`：查询自动化契约能力集。
  - `flutter_design.upstreams`：展示官方与第三方 MCP 状态、仓库、命令与可用性。
  - `flutter_design.refresh`：平滑重启上游 MCP 并重新发现工具/资源。
  - `flutter_design.sync_upstreams`：从 GitHub 源码构建/更新本地二进制。
  - `flutter_design.components`：发现 77 个双语条目，按中文/英文名称批量返回使用要求及平台契约。
  - `flutter_design.reference_links`：直出参考 GitHub 仓库列表。
  - `flutter_design.doctor`：健康体检，报告 Flutter/Dart SDK 真实路径、上游状态与脱敏诊断。
- 官方 Dart / Flutter MCP 上游工具 14 项（analyze_files, dtd, flutter_driver_command, get_runtime_errors, hot_reload, hot_restart, lsp, pub, pub_dev_search, read_package_uris, rip_grep_packages, roots, vm_service, widget_inspector）在真实 stdio 下成功聚合，总工具数达 22 项。
- 本地资源 8 个：
  - `flutter-design://components`
  - `flutter-design://selection-policy`
  - `flutter-design://reference-links`
  - `flutter-design://skill`
  - `flutter-design://skill/controls-navigation`
  - `flutter-design://skill/pages-layout`
  - `flutter-design://skill/architecture-theme`
  - `flutter-design://mcp/upstreams`
- 本地资源模板与上游资源聚合：
  - 本地模板：`flutter-design://skill/{section}`（支持动态读取任一 Skill 分区文档）。
  - 上游资源统一命名空间映射：`flutter-design+<prefix>://<encoded-upstream-uri>`，消除跨上游 URI 冲突。
  - 完整保留 RFC 6570 模板占位符（如 `{path}`），客户端变量替换后可直接反向路由至上游原 URI。
- 官方 Dart MCP 资源能力与 SDK 限制真实记录：
  - Dart SDK 3.13.4（dart_mcp 1.2.0）在 initialize capabilities 中声明了 `resources: {listChanged: true, subscribe: true}`。
  - 但在无实时运行 Flutter 应用连接（无 live DTD / VM Service 实例）冷启动状态下，官方 Dart MCP 现阶段在 `resources/list` 与 `resources/templates/list` 中实测返回空列表 `[]`（resourceCount 为 0）。
  - 官方 Dart MCP 将静态依赖探索交由 `read_package_uris` 与 `rip_grep_packages` 工具承载，而 resources/read 必须依赖 DTD 动态运行时注入资源。
  - 已使用 SDK 自带的官方 Dart MCP 连接真实 Flutter debug 应用的 DTD：冷启动 Dart 资源数为 0，连接后为 1，资源为 `runtime-errors://0`。通过统一入口的 `flutter-design+dart://runtime-errors%3A%2F%2F0` 读取到 1 段、20,000 字符的真实 Flutter 布局错误内容。
  - 错误由任务自有的测试应用主动产生；读取没有经过模拟上游。公开资源列表与读取结果的 `contents[].uri` 均保留上游命名空间，正文保持原样。
  - 官方实现依据：[`DtdSupport._addVmService`](https://github.com/dart-lang/ai/blob/main/pkgs/dart_mcp_server/lib/src/mixins/dtd.dart) 注册运行时错误资源；无连接时空列表是正常状态。
- 消费者 Roots 双向转发：
  - 遵循标准 MCP 生命周期：仅在接收到客户端 `notifications/initialized` 通知后发起 roots/list。
  - 异步非阻塞调度：长时间运行的工具调用不会阻塞后续客户端 roots 响应或通知。
  - 移除已废弃非规范入站 `roots/list` 别名（返回 -32601 Method not found）。
  - 移除纯文本路径兼容降级：严格校验 RFC 3986 标准 `file:` URI，拒绝非法纯路径。
  - 上游发起的 `roots/list` 请求被正确路由，保留请求 ID 并回传真实消费者工作区根目录。
- 错误信息与凭证脱敏：
  - 使用 `replaceAllMapped` 修复 Dart `replaceAll` 不展开 `$1` 捕获组的缺陷。
  - 实时脱敏 JSON 字段（`apiKey`、`token`、`password` 等）、URL 用户认证信息及 VM Service WebSocket 鉴权令牌。
- 上游进程异常恢复：
  - 上游进程异常退出时立即通知并清空 pending 请求，记录脱敏退出错误，防止超时挂起。
  - 并发启动共享同一个握手过程。stdio 使用 IOSink 的有序写入队列，不在请求之间调用会暂时绑定 sink 的 `flush`，避免上游 Roots / ping 回复与请求并发时触发 `StreamSink is bound to a stream`。
  - 64 个交错上游 Roots 请求全部得到回复，消费者请求读取循环保持可用。

## MCP / Flutter 自动化参考仓库
配置单一来源：command\flutter-design-mcp-upstreams.json

当前参考链接：
1. https://github.com/dart-lang/ai（官方 Dart / Flutter MCP）
2. https://github.com/Arenukvern/mcp_flutter（Flutter MCP Toolkit v3）
3. https://github.com/devstroop/flutter-devtools-mcp（Flutter Devtools MCP）
4. https://github.com/code-growers/flutter_maestro_mcp（Flutter Maestro MCP）
5. https://github.com/leancodepl/marionette_mcp（Marionette Flutter MCP）
6. https://github.com/Osso/flutter-cli
7. https://github.com/andrzejchm/fdb
8. https://github.com/FlutterFlow/flutter_mate
9. https://github.com/flutter/agent-plugins
10. https://github.com/dart-lang/skills

## 当前组件索引（50 项全部列入）
权威来源：skill-package\flutter-app-design\component_index.json
当前工作树实测 50 个 app-owned 组件条目：

Actions (1):
- AppAdaptiveActionMenu

Control (2):
- AppCustomPaintedSignalControl
- AppSliderOverlay

Dialog (2):
- showAppMaterialDialog
- AppMaterialNameDialog

Editor (1):
- AppTextEditor

File (2):
- AppFilePickerButton
- AppMoreWaysToOpenButton

Layout (5):
- AppMasterDetailContentViewport
- AppAdaptiveMasterDetailLayout
- AppVerticalSplitRatioHandle
- AppResponsiveGrid
- AppResponsiveGridItemSizing

List (1):
- AppPagedProjectList

Material (3):
- AppAcrylicMaterial
- WindowsBackdropMaterial
- AppWindowsBackdropController

Media (3):
- AppImageViewerEditor
- AppMusicPlayer
- AppVideoPlayer

Motion (2):
- AppFadeExpandTransition
- AppIndependentPageTransitionsBuilder

Navigation (8):
- AppAdaptiveNavigationBar
- AppAdaptiveConversationSidebar
- AppCategoryBar
- AppContentPageSwitcher
- AppMasterDetailPageRoute
- AppLiquidGlassBottomBar
- AppSidebarLayout
- AppSidebarMasterDetailLayout

Notification (4):
- AppDynamicIslandMessage
- AppToastHost
- AppToastScope
- AppToastController

Page (4):
- AppLiquidGlassPage
- AppMasterDetailPaneHeader
- AppPageHeader
- AppSettingsPage

Progress (2):
- AppCircularCapacityIndicator
- AppWavyProgressIndicator

Selection (3):
- AppAnchoredDropdown
- AppPinnedMultiSelectLayout
- AppAdaptiveMultiSelectActionBar

Shell (2):
- WindowChrome
- AppWindowsShell

Surface (1):
- AppSeamlessCard

Theme (1):
- AppTheme

Web (1):
- AppWebShowcaseServer

Workspace (2):
- AppDetachableSessionRegistry
- AppTabbedWorkspaceController

## Material 选型替代策略
当前明确排除（由自有组件替换）：
- AlertDialog -> showAppMaterialDialog
- DialogRoute -> AppMaterialDialogRoute
- BottomNavigationBar -> AppAdaptiveNavigationBar / AppLiquidGlassBottomBar
- SnackBar -> AppToastHost
- file_picker plugin dialogs -> AppFilePickerButton + AppFileBrowserPlatform

当前明确允许继续使用官方 Material 3：
- NavigationBar
- NavigationRail
- ListTile
- Card
- MenuAnchor
- Slider
- SegmentedButton
- TextField
- SearchBar

## Skill 状态与减重成果
- 根文件：`skill-package\flutter-app-design\SKILL.md`（6133 字节，严格符合 <= 6144 字节上限，全英文）。
- 中文镜像：`skill-package\flutter-app-design\references\SKILL.zh-CN.md`（与根文件 13 个规范分区路由严格对称）。
- 关键重构分区：`references\controls-navigation.md`：
  - 初次从 13,089 字节精简至 9,037 字节；新增滑块语义宿主规则后仍保持按产品语义选型的结构。
  - 彻底剥离 package 内部动画毫秒数、1.14x 缩放、sin/cos 插值、spring 刚度阻尼、具体 dp 像素等实现细节。
  - 全面收敛为“语义 -> 使用哪个公共组件 -> 业务负责什么 -> 禁止什么”契约模式。
  - 保留全部原有 49 个组件的产品交互选型语义，并补充 `AppSliderOverlay`。
  - 自绘文件选择和打开方式保留跨平台禁令：不得静默回退系统 picker；禁止用系统 chooser 冒充应用自绘列表。

## 新建工程自动解决层级色与亚克力的方式

1. 从标准模板 25 创建工程，并按 Initialization 清单物化工程身份、签名及回执；现有工程可接入 `flutter_design` 公共 package。模板新增公共滑块语义宿主，现有 82 个受管文件。初始化由 Skill 指导执行模板物化和适用验证，不存在名为 `Initialize-FlutterProject.ps1` 的通用一键初始化脚本；模板自身 baseline 不能冒充新项目完成回执。
2. `AppTheme.create` 统一 Material 3 surface/container 角色，直接采用可用的系统动态调色板。页面消费共享主题和页面头，不自行推导另一套层级色或给标题栏添加底色。
3. `AppWindowsShell` / `WindowChrome` 提供常驻共享底层背景及透明标题 overlay；`AppWindowsBackdropController` 和公共材质组件负责原生启用结果与渐变进度。页面切换复用这个底层，不在每个页面重新加载亚克力。
4. Windows caption、backdrop、打开方式和应用外浮窗由 `flutter_design_windows` 插件承载。package 的相对 path 依赖经 `pub get` 自动传播到官方插件注册图，标准模板内置同一插件；原生更新后完整重建 Windows。
5. 亚克力只用于主底层背景与导航表面；按钮、卡片、弹窗、菜单和详情内容面保持各自的不透明 Material surface。标题 overlay 继承其下方背景，页面标题统一使用公共页面头。
6. 标准模板 manifest 只更新受管理且仍属于模板的文件；业务自定义保留为 fork。公共组件更新在 package/plugin 层完成，展示应用与下游业务只消费 API。

模板版本以 `standard_template_manifest.json` 和 `.flutter-app-design-template.json` 为准，交付树当前均为 25。`references/initialization.md` 的模板标记和回执 JSON 示例已对齐到 25，并明确执行时读取实际 metadata；安装 Skill 同步。保留中的旧主树 manifest 为 13，其示例只前向对齐到本树的 13，没有覆盖旧主树的其他差异。新建工程和当前验证使用本文指定的交付树。回执协议仍为 `schemaVersion: 1`、`skillMarker: flutter-app-design@init-1`，只有实际检查通过、身份物化、适用签名物化后才能写 `state: complete`。

这里的“自动解决”指模板已接线共享主题、背景宿主和平台插件，下游使用标准壳和公共组件即可继承这些实现。系统调色板是否可用、原生材质是否成功启用仍由运行环境决定；浏览器和 Android 的演示不构成 Windows 原生亚克力验收。

本地包验证命令：

```powershell
pwsh -NoProfile -File command/Test-FlutterPackage.ps1 -SkipRootTests
```

此项目 `publish_to: none`，交付方式为本地 ZIP。门禁实际解压所产 ZIP、生成独立 stock Windows 宿主、执行依赖解析与分析、核对插件解析位置并运行公共组件测试。pub.dev 的 hosted 依赖限制不适用于此交付契约。模板 25 新增滑块后的当前门实测 334 个文件逐字节一致（ZIP 共 354 项，包含目录项），插件从归档内解析、消费者夹具未修改；旧模板 24 的 331 个文件仅为历史计数。

## 桌面滑块无障碍树修复

### 新增目标：桌面 DPI 与全局文字大小

用户在 2026-10-13 明确要求桌面缩放同时处理全局文字大小。本轮源码已将紧凑控件密度与默认排版分开，删除旧统一字体缩小系数，桌面中英文、dense 与 tall 排版使用同一角色字号，保留各脚本字重、行高与 glyph fallback。公共 `AppTextScale` 在窗口壳、Navigator、菜单、弹窗和 Toast 上方合成应用偏好与系统 `TextScaler`，保留系统非线性曲线、嵌套时只合成一次。显示 DPI 继续由原生窗口和 Flutter 引擎负责，不参与应用字号的重复乘法；移动端应用比例保持 1。

`AppTextScalePreferences` 通过官方 `shared_preferences` 保存偏好，滑动只预览，释放、键盘提交和恢复默认才写入。标准设置的“外观 → 显示 → 文字大小”消费公共 `AppTextScaleSetting`。`AppResponsiveGrid.scaleWithText` 可选地调整文字卡片的宽度约束与高度，媒体宽高比保持原值；主从标题的标准高度改为最小高度，导航行、选中框、拖动坐标共用实际文字测量结果。

新建工程通过标准模板 26 自动接入：`main.dart` 创建公共偏好 controller，原生端在首帧前加载，Web 在首帧后加载；应用根部接入 `AppTextScale`，主题使用 `AppTheme.create`，系统文字更新继续来自 Flutter 官方 Windows watcher。常规页面只消费公共 API。模板维护源、安装 Skill、组件索引和 manifest 均已同步，索引 53 项、86 个受管文件、模板 ZIP 138 项，逐字节核对零漂移；根 Skill 和初始化回执未改。

本轮已通过 73 项字体、DPI、非线性缩放、设置拖动、导航选中/拖动、卡片布局和既有导航回归，代码分析 0 issue。完整 package 与独立 ZIP 消费者门项、Windows 新构建及实际文字设置验收仍在进行；最终发布前更新本段，不把 v1.4.1 的旧二进制或模拟器截图算作新版本证据。

已检查开源依据：[Flutter Windows SettingsPlugin](https://github.com/flutter/flutter/blob/master/engine/src/flutter/shell/platform/windows/settings_plugin.cc) 已读取并监听 Windows Accessibility `TextScaleFactor`，直接复用其 `MediaQuery` 更新；[fluent_ui Typography](https://github.com/bdlukaa/fluent_ui/blob/master/lib/src/styles/typography.dart) 给出了适合桌面阅读的角色字号参考。公共实现、显示设置、标准模板及安装 Skill 应一起交付，并验证中文本地化、非线性系统文字缩放、DPI 组合和大字号布局；不能把正文缩小或关闭无障碍缩放当作修复。

### 当前 Android 模拟器实际复验

2026-10-13 22:21–22:39，已在原有 MuMu 0（`127.0.0.1:16384`）对当前 `1.4.1 / versionCode 4043` 实际触摸及旋转测试。竖屏底部导航、横屏侧栏、一级分类切换、设置保存 Toast、恢复默认确认窗、统一标题底色、宽屏详情圆角、主从 1:6 与 6:1、比例条松手及返回再进入恢复细条、独立主从路由和网格滑块状态保留均通过。三张比例条截图的实际同色核心宽度均为 6 个物理像素，释放与重新进入相同；不是沿用旧报告。

网格建议宽度由 380 调到 450 dp，横屏文章卡实际宽度由 399 变到 434 dp，旋转后仍保留 450 dp。当前应用进程日志未匹配 fatal、Unhandled Exception、Flutter error 或 RenderFlex overflow；Activity Manager 显示启动以来无 ANR。已恢复原尺寸覆盖 `780x1688`、密度 320、旋转 0，保留模拟器和应用运行；16416 的其他工程及物理设备未操作。证据：`.tmp/android-emulator-current-20261013-1818/report.json`、`handle-measurements.json` 和 `root-*.png`。该范围不证明 Windows 原生材质、系统黑屏根因或尚未交付的桌面文字修复。

- 已复现 Flutter 3.47.5 的上游问题 [#190357](https://github.com/flutter/flutter/issues/190357)：官方 `Slider` 放入新路由或弹窗时，增量语义包包含没有父节点的空节点，Windows AXTree 会拒绝更新。只看最终 Dart 语义树或窗口画面无法证明此问题不存在。
- 公共 `AppSliderOverlay` 复用上游的局部 `Overlay.wrap` 方案，使值提示 portal 归属于滑块的局部 overlay；官方 Material 绘制、键盘、拖动、值提示与可调节语义全部保留。没有关闭无障碍，也没有改 SDK。
- 展示页、音乐/视频播放器、图像编辑器的官方滑块共用该组件，标准模板和包导出同步。推入页面、桌面弹窗、键盘调整和拖动显示值提示的回归测试逐包检查节点可达性，全部通过。
- 当前 Windows Release 的实际网格拖动、键盘调整和 Esc 返回产生 0 次 AXTree 错误；增量语义包回归 2/2 通过。UIA 只暴露 Flutter view，MSAA 属性读取未完成，因此没有声称完整读屏软件验收通过。
- 这是 Flutter portal 的专属修复。当前消费者和平台运行证据已用于 v1.4.1 发布；本修复不等于 Windows Explorer 黑屏或所有引擎无障碍崩溃都已解决。

## 测试与验证证据
- `tool/flutter_design_mcp_server.dart` 代码分析通过：`dart analyze` 0 issues。
- 协议测试：`command\Test-FlutterDesignMcp.ps1`
  - 虚拟上游模式：8 owned tools + 4 aggregated tools + 8 local resources + 3 namespaced upstream resources + 1 consumer root，耗时 0.06s 全部断言通过。
  - 真实上游模式 (`-RealUpstreams`)：官方 Dart MCP 上游成功启动，真实 stdio 聚合 14 项 Dart 核心工具，双向 stdio roots 请求与凭证脱敏全部验证通过。
  - `-RealUpstreams` 中官方 Dart 为真实进程，其他上游仍使用缺失、退出和正常服务夹具，验证故障边界；这不代表第三方服务器均已安装。
- 真实运行验收：`command\Test-FlutterDesignMcpRuntime.ps1` 使用项目的实际上游配置，实测共 22 个工具（8 自有 + 14 官方 Dart），连接 DTD 后 1 个官方资源、1 段读取内容、20,000 字符；资源 URI 在返回内容中保持命名空间。运行错误异步到达时，读取最多等待 10 秒，本次第 6 次读取取得内容。
- 最终证据（位于交付工作树，不打入发布归档）：
  - `.tmp/mcp-fixture-final-20261013.log`：命名空间、RFC6570 模板、64 次 Roots、异常退出和脱敏回归通过。
  - `.tmp/mcp-official-final-20261013.log`：官方 Dart stdio 工具聚合通过。
  - `.tmp/mcp-runtime-current-20261013.json`：真实官方 DTD 资源列出与内容读取通过。
  - `.tmp/root-tests-slider-overlay-20261013.log`：当前根测试 316/316 通过。
  - `.tmp/root-analyze-slider-overlay-20261013.log`：完整分析 0 issues。
  - `.tmp/windows-slider-native-report.json`：当前原生滑块交互 0 AXTree 错误，保留读屏验收限制。
  - `.tmp/web-runtime-slider-20261013.json`：新浏览器会话首帧、鼠标/键盘滑块、返回、设置页与桌面弹窗通过，0 errors；Skwasm 单线程与 Noto 缺字共 2 项警告保留。
  - `.tmp/package-gate-slider-20261013.log`：当前模板 25 ZIP 的真实独立消费者门禁通过，334 个文件逐字节一致，夹具未修改。
  - `.tmp/installed-skill-slider-20261013.json`：安装 Skill 前向同步完成，50 个组件、模板 25、82 个受管文件零漂移。
  - `.tmp/android-runtime-slider-20261013/report.json`：最新原签名 4043 APK 的网格拖动、横竖屏状态保留和视频时间轴/音量交互通过，0 fatal/overflow；已恢复旋转设置与任务自有模拟器停机状态。

当前三平台 Release 已构建：Windows 93.5 秒、Android 125.4 秒、Web Wasm 112.4 秒。Android 三 ABI 已去除调试段、完成 16K 对齐并以原签名通过 v2/v3 验证；最新 APK 的受影响运行流程已补验。已验证的旧光学与运行证据仅用于代码未改变的对应范围。浏览器警告、完整读屏检查限制与仅使用现有 MuMu 0 的范围均保留在对应报告中。

协议和运行时复验：

```powershell
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1
pwsh -NoProfile -File command/Test-FlutterDesignMcp.ps1 -RealUpstreams
# 先运行带已知布局错误的任务自有 Flutter debug 应用，并读取 --print-dtd 给出的地址。
pwsh -NoProfile -File command/Test-FlutterDesignMcpRuntime.ps1 -DtdUri $dtdUri -RestartRuntime
```

`-RestartRuntime` 会通过官方工具重启所连接的测试应用，用于在监听建立后产生已知错误；普通读取可省略此参数。健康应用的错误资源可能返回空内容，本门禁要求已知错误夹具提供非空内容。报告只保留计数与资源元数据，不保存 DTD 鉴权地址或原始错误正文。
- 模型与推理环境分析：
  - 经排查，`google/gemini-3.8-flash-high` 属于由本地代理在模型别名层直接绑定 high thinking 的路由配置。
  - 在 `dsh-suite.patch.yml` 中该模型未声明 `reasoningEfforts` 选项映射，因此传递 explicit 参数 `--reasoning high` 会触发 `unknown reasoning effort high` 报错。
  - 在 `dsh-models.mjs` 中设置 `reasoning: null` 可避免非法传参，模型底层依然保持 fixed-high 思考输出，无隐式降级，无秘钥暴露风险。

上述最后三项描述已检查的脚本配置，不构成当前请求链健康证明。两个 OpenCode Go 路由此前生成请求返回 `429 / GoUsageLimitError`；后续官方 usage 查询均为 HTTP 200，但两个独立账户的月窗口均为 100%、`rate-limited`，不是生成调用健康。两路重置时间分别为 UTC `2026-11-02T10:59:17Z` 与 `2026-10-27T14:37:36Z`，不继续对它们发送生成请求。另一个同模型备用路由的实际 Responses 调用为 403，也不能用模型列表 200 代替验收。

2026-10-13 12:34 的 Gemini 真实 SSE 验证仍为 FAIL：普通、思考和工具请求均 HTTP 429，错误码 `provider_retry_after`，首个请求要求等待约 86,081 秒。证据为 `D:\vibecoding\project\codex-cockpit-guard\verification\gateway\current-routing-audit-20261013\gemini-after-reboot-1227.json`；其中没有成功工具调用。当时验证器在第一轮 429 后仍发出后续请求，这个本地缺陷已在 [guard v1.0.16](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.16)、源码 `565d4ea` 修复：普通或思考请求 429 后停止该模型后续生成，记录 skipped 并保留 FAIL；其他独立模型继续验证。

真实 localhost HTTP / SSE 回归 5/5 通过：首请求 429 只发 1 个 POST，思考请求 429 只发 2 个 POST，第二个普通请求 429 也停止余下请求；健康路径保留 4 个 POST、思考事件、函数调用和工具回传，另一个健康模型继续完成。修复前相同用例实际观察到多余 POST，修复后满足上述计数。报告为 `D:\vibecoding\project\codex-cockpit-guard\verification\gateway\current-routing-audit-20261013\sse-rate-limit-regression.json`，Python 编译检查通过；发布脚本还通过 31 个 PowerShell 文件语法门及 131 个 JSON 解析门。本次回归未调用受限供应商，不意味着其额度恢复或实际请求链已健康。

guard 的 [v1.0.15](https://github.com/nekobyran/codex-cockpit-guard/releases/tag/v1.0.15)、源码 `650e748` 已为 44 的 Chat 上游配置直接加载函数定义和 Responses Lite，当前 v1.0.16 保留这些改动及 v1.0.13 的限流分类修复。本轮原生 44 子代理实际仍在工具注册阶段返回 `unsupported_tool`（Responses `tool_search`），重试一次后同错；这不能冒认为已恢复，也不能归类为供应商额度或源码错误。11 / 22 无可用执行输出时只记执行未完成，不虚构失败次数；执行句柄消失后专家接手了本次局部修复。最新用户规则为快速子代理 11 / 22 / 44 / Gemini、high 思考，失败重试一次后换模型；叶子代理不得派生。

## 下游消费与接手命令

### 现有工程接入公共 package

工程根目录已存在且 `pubspec.yaml` 有效后，运行已提供的入口；这里 `$consumerRoot` 应赋值为用户实际业务工程目录：

```powershell
$sourceRoot = 'D:\vibecoding\project\flutter-design\verification\nav-motion-rebased'
pwsh -NoProfile -File "$sourceRoot/command/Update-FlutterDesign.ps1" -ProjectRoot $consumerRoot -DryRun
pwsh -NoProfile -File "$sourceRoot/command/Update-FlutterDesign.ps1" -ProjectRoot $consumerRoot
```

业务代码使用公共入口 `import 'package:flutter_design/flutter_design.dart';`，消费 `AppTheme`、`AppWindowsShell`、标准页面 / 导航 / Toast / 弹窗 / 网格等组件。只接业务模型与回调；不要在展示应用或业务页面重写包内材质、布局、拖动条或动画逻辑。该入口建立本地 path 依赖并升级依赖解析；它不会为任意现有业务页面自动重写 Widget Tree。原生插件更新需完整 Windows 重建，hot reload 不足以更新 C++ 宿主。

### 标准模板工程更新

从发布的标准模板归档物化新工程后，按初始化清单完成唯一身份、签名与回执。对于已有模板工程，先查看 ownership 更新计划，再应用：

```powershell
pwsh -NoProfile -File "$sourceRoot/skill-package/flutter-app-design/tools/update_standard_template.ps1" -Root $consumerRoot -WhatIfOnly
pwsh -NoProfile -File "$sourceRoot/skill-package/flutter-app-design/tools/update_standard_template.ps1" -Root $consumerRoot
```

更新器按 manifest 和 ownership 管理文件；已 fork 的业务自定义保留。缺失旧版本 provenance 时，使用该脚本的 `-BaselineTemplateRoot` 或 `-BaselineReleaseTag` 提供真实基线，不能从旧备份覆盖当前工程，也不能把未知文件冒认受管文件。公共 package 的更新和模板受管文件传播是两个明确入口。

### MCP 接入与复验

```powershell
pwsh -NoProfile -File "$sourceRoot/command/Invoke-FlutterDesignMcp.ps1" -ProjectRoot $sourceRoot
```

此命令是长期运行的 stdio MCP 服务，由 MCP 客户端管理进程和协议输入输出，监听使用无界面终端。先调用 `flutter_design.doctor` 核对 SDK 和上游，再用 `flutter_design.components` 选公共组件，`flutter_design.reference_links` 查询已有开源参考。官方 Dart 资源依赖真实 DTD 连接；无运行实例时资源为空是正常情况。第三方参考仓库列表不等于全部第三方 MCP 已安装。

## 仍待解决的目标与下一步

下表为历史快照：FlutterDesign 交付行与初始化模板行仍停留在 v1.5.1 / 模板 28，当前发布与构建状态见文首“当前版本与模板状态”；表中其余未闭环项继续有效。

| 目标 | 当前结果 | 接手行动与证据边界 |
| --- | --- | --- |
| FlutterDesign MCP / Skill / package / 模板转交 | v1.5.1 正式交付；MCP 2.2.0、77 个双语条目、模板 28，8 个附件 uploaded（含当前独立 Web Wasm ZIP 与启动截图） | Windows 插件退出修复随 package/plugin/template 传播；未变的平台保持正式 v1.5.0 二进制身份。以交付树源码和对应平台报告为准 |
| 老线程改动恢复 | 导航、Toast、桌面贴顶弹窗、网格尺寸与目录入口等已进入公共实现及演示 | `.tmp/branch-integration-current-20261013.json` 证明当时已提交分支历史已合入；不能据祖先关系断言主树所有未提交修改均已交付 |
| Windows 黑屏 / 任务栏消失 / 异常重启 | **未闭环，已有新 BugCheck 证据** | 10-13 12:20:15.5 启动，12:20:17 Kernel-Power 41 的 BugcheckCode=257，即 `0x101 CLOCK_WATCHDOG_TIMEOUT`，P4=0xc 指向逻辑处理器 12；尚未确认 P/E 核拓扑。同期 volmgr 46 / 161 表明转储初始化及写入失败。10-13 17:42 已为 Explorer 与 DWM 启用本地小型转储（DumpType 1 / DumpCount 3 / DumpFolder `build\crashes\shell`，此前不存在），微软文档说明该配置独立于 WER；全局 WER 服务仍为 Disabled（WerSvcStartType=Disabled、GlobalWerDisabled=1）。当前尚未产生实际新转储（ActualDumpCreated=false），`volmgr` 未闭环（KernelVolmgrResolved=false）。仍不能据此归因 Flutter、某驱动或 Intel 退化；继续建立可用 dump 捕获并按微软调试建议分析。10-13 18:01 起又记录两次 Kernel-Power 41（BugcheckCode=257）：18:11:03 P4=0x12（逻辑处理器 18）、18:12:06 P4=0xe 且 WHEABootErrorCount=1；两次均伴随 volmgr 46 / 161 对 `\Device\HarddiskVolume5` 的 status `0x00000053`。已获得真实小型内核转储 `101326-8921-01.dmp`（5,365,134 字节，18:11:07 写入 `build\crashes\kernel`），`!analyze` 符号匹配成功：BugCheck 101、P4=0x12、挂起 PRCB `ffff96804c551180`、检测点 `nt!KeAccumulateTicks+0x6eb`、桶 `CLOCK_WATCHDOG_TIMEOUT_nt!KeAccumulateTicks`。`nt` 只是检测/触发点而非根因，小型转储缺页，无法据此将挂起归因到具体驱动；证据见 `.tmp/hardware-watchdog-20261013/kernel-dump-verified.json` |
| API Reconnecting / 429 | **Gemini 生成与 DSH 原生工具回传通过；Go 生成未恢复，且出现独立并发门槛** | guard v1.0.16 保留首个 429 后停止同模型生成的修复。10-14 Gemini 原路由、10-15 修正 HTTP 协议后的备用入口均完成普通、思考、工具调用及回传，0 失败。10-16 DSH 原生 `read` 工具往返 15,487ms 完成、end_turn、答案精确匹配、主线程独立复核通过；44 与 55 本轮原生只读工具分别执行成功，44 未再 402、55 未再 429。随后 `native_artifact44` 遇到真实 `tier_limit_exceeded` membership 并发上限 11/10，重置 UTC `2026-10-15T16:50:30Z`；根收缩并发后重试一次成功，该门槛不写成持续阻塞。两个 Go 账号官方用量仍为 100% / `rate-limited`，本轮未向 Go 发送生成，不记生成恢复 |
| 消费者插件 DLL 复用与关窗 | **正式 DLL 已传播，实际关窗通过** | `community_admin` / `community_user` 两处插件与正式 v1.5.1 DLL 逐字节一致；各两次普通 WM_CLOSE 均 exit 0，前台保持且锁释放。证据：`.tmp/neko-flutter-design-dtor-forward-20261015/consumer-runtime-close-20261016.json`；业务源码未重新构建 |
| 完整 Windows 读屏 | 未完成完整 UIA / MSAA 读屏验收 | 已验证 Slider 增量语义包及原生拖动 / 键盘 / 返回 0 AX 错误，另补真实读屏软件验收才可扩大结论 |
| 初始化模板示例版本 | 交付树与安装 Skill 已对齐 28，执行时读取实际 metadata | 已发布历史归档保持原交付身份；不伪造回执。旧主树仍保留自定义 manifest 13，新工程使用安装 Skill 或本次模板 28 入口 |
Web 的 Skwasm / Noto 警告及 Android 仅 MuMu 0 的范围保留，不扩展为所有浏览器或物理设备通过。

### 当前 Windows 证据与具体接手方案

- 当前硬件为 Intel i5-13600KF、14 核 / 20 逻辑处理器，SMBIOS 主板字符串为 `CVN B760M FROZEN WIFI D5`。已找到官方 D5 V20 型号页 919；刷写前仍需确认实物修订号。BIOS 日期为 2022-12-06，AMI SMBIOS 字符串为 `5.27`，不能将它与厂商发行编号直接比较；当前及前一微码均为 `0x107`。
- 微软 [0x101 文档](https://github.com/MicrosoftDocs/windows-driver-docs/blob/staging/windows-driver-docs-pr/debugger/bug-check-0x101---clock-watchdog-timeout.md) 说明该错误是辅助处理器未及时处理预期时钟中断，P4 是挂起处理器索引。取得实际 dump 后使用 `!analyze`、`!pcr`、`!prcb`、`!irql` 等分析；目前只有事件参数，尚不能确认挂起代码。
- C 盘 pagefile 为 32,768 MB（本轮未扩容 C 盘页面文件；D 盘可用约 100.29 GB，足以容纳内核转储）。LogEvent=1、AutoReboot=0 不变；10-13 20:12 将 CrashDumpEnabled 从 3（小内存转储）改为 2（内核内存转储），DumpFile 由 `%SystemRoot%\MEMORY.DMP` 改到 `D:\vibecoding\project\flutter-design\build\crashes\kernel\MEMORY.DMP`，MinidumpDir 指向同一目录。该配置尚未被任何真实崩溃验证，需下一次真实 BugCheck 才能确认写入路径与 DumpFilters 生效，不得声称它产生了现有转储；证据见 `.tmp/hardware-watchdog-20261013/kernel-capture-upgrade.json`。`DumpStack.log.tmp` 存在且为 12,288 字节，只读打开被拒绝；未修改 ACL 或驱动。完整 DISM ScanHealth 已 exit 0，只证明组件库未发现损坏。
- 已通过 [七彩虹精确型号官方页](https://www.colorful.cn/home/DownLoadInfo?id=919&mid=84) 取得 BIOS 1016（2025-10-23）官方 ZIP，28,272,561 字节、14 个条目，能正常打开。包内包含型号一致的 BIN / CAP、EFI 文件、`startup.nsh` 和两份 PDF 教程；已只读检查目录、脚本及教程，没有执行 EFI。对包内 16,777,216 字节 BIN 只读解析发现 CPU 签名 `B0671` 含两条 `0x12F` 微码头记录，日期 2025-03-17（偏移 11366400、12123136；dataBytes 219044 / totalBytes 219136），另有一条较旧 `0x104` 微码（偏移 12615680，日期 2022-04-19）。当前系统仍运行 `0x107`，尚未刷写或执行，不能写成已经升级。
- 1016 发行说明要求 UEFI DOS 更新并禁止刷回旧 UI BIOS。包内快速教程要求把 EFI 文件夹置于 FAT32 U 盘根目录，关闭 ME 写保护后保存，再从 F11 选择 UEFI U 盘；进入 Shell 会自动开始写入。固件写入及重启需最终明确批准；当前未准备 U 盘、未启动刷写介质、未执行更新。批准前先确认实物型号与可用介质，批准后按官方教程完成，再核对 BIOS / 微码、转储捕获及真实工作负载是否复现。旧固件是维护缺口，不等于已证明黑屏根因。
- 用户问「你刷 bios 干什么」不是刷写授权；固件更新仍待定，当前不催促批准，优先软件转储与 API 取证。固件解析只读进行，固件执行 / 重启 / 已应用微码状态均未发生，后续仅在拿到明确批准后才按官方教程执行。

验证器 429 停止请求已交付。下一步优先级为：原生工具协议验证 → dump 捕获与系统根因取证 → 获批准后执行官方固件维护并复验。文档转交完成与上述运行问题闭环分别记录；不通过降低性能、强制蓝屏或压力测试代替根因处理。

发布与接手证据补充：

- `.tmp/github-release-v141-20261013.json`：正式 Release 和 11 个附件状态；发布地址可实时核对。
- `.tmp/gate-evidence-v1.4.1.json`：当前 26 项门与逐项报告路径。表中的早期恢复记录和 `sourceFreeze` 历史说明不能覆盖后来正式发布事实。
- `.tmp/windows-runtime-optical-final-20261013.json`：实际窗口统一标题背景、导航延伸、详情圆角、比例极限及松手 / 返回缩小、Toast、桌面弹窗与玻璃效果。
- `.tmp/transfer-doc-final-status-20261013.json`：本次轻量系统采样、实际路由限流分类及文档修订验证；不保存密钥或原始鉴权数据。
- `.tmp/shell-crash-20261011/system-restarts-current-20261013.json`：已知非正常重启事件；旧 Explorer 转储只用于其对应历史崩溃。
- `.tmp/hardware-watchdog-20261013/current-evidence.json`：当前硬件、微码、12:20 的三个系统事件、页文件与小型转储配置的实际读回。
- `.tmp/hardware-watchdog-20261013/firmware-source.json`、`.tmp/hardware-watchdog-20261013/archive-entries.json`、`.tmp/hardware-watchdog-20261013/firmware-review.json`：官方 1016 来源、成功下载状态、包目录及可审查更新方案；没有固件执行或根因已解决的声明。
- `.tmp/hardware-watchdog-20261013/local-shell-capture.json`：Explorer 与 DWM 本地小型转储的实际读回；参考微软 [collecting-user-mode-dumps](https://github.com/MicrosoftDocs/win32/blob/docs/desktop-src/wer/collecting-user-mode-dumps.md) 说明该配置独立于 WER disabled，全局 WER 服务仍为 Disabled，WerSvcChanged=false，无新转储、KernelVolmgrResolved=false。
- `.tmp/hardware-watchdog-20261013/microcode-header-candidates.json`：官方 1016 包内 CPU 签名 B0671 的两条 `0x12F` 与一条 `0x104` 微码头候选；checksum/firmware 执行/已应用状态均为 false，不构成已升级声明。
- `.tmp/hardware-watchdog-20261013/kernel-capture-upgrade.json`：本轮 CrashControl 改动前后值、DumpFile 新路径、pagefile 与 D 盘容量的实际读回；明确该配置尚未被真实崩溃验证。
- `.tmp/hardware-watchdog-20261013/kernel-dump-verified.json`：18:11 真实小型内核转储的实际分析读回（BugCheck 101 / P4=0x12 / 符号匹配桶），并记录 `nt` 仅为检测点、小型转储缺页无法归因具体驱动、且该转储不由本轮配置产生的边界。

历史补充发布 [Kotlin Design density correction (2026-10-13)](https://github.com/nekobyran/flutter-design/releases/tag/kotlin-design-density-20261013) 保留为正式 Release 事实，源码 `565b719`。Kotlin 附件自此归独立工程维护；原 v1.4.1 的 Flutter 二进制及运行证据保持其原身份。

整体任务保持进行中。接手者优先推进有实际证据的未闭环问题；不要因为文档、Flutter Release 或 NekoCommunity 启动优化已交付而关闭 Windows / API 目标。

### 请求来源诊断的执行限制（2026-10-27 午间）

自动审批拒绝了创建并启动临时终端字体诊断脚本的操作，仅返回 `blocked by policy`，没有更具体理由；该次命令未执行，未启动诊断进程。未换工具重复执行同一被拒操作。替代能力检查发现 browser-act 未安装，CodexMax managed browser capabilities 的 available=false；内置浏览器只提供 console logs，没有 CDP Network initiator/loadingFailed 接口，因此没有取得请求来源证据。正式源码、构建产物和已发布附件保持各自身份，字体取消根因与首帧优化交付仍未完成。
# FlutterDesign upload

根目录一键入口：`upload.ps1`（PowerShell 7）。它复用当前 package 门禁和客户端构建入口；只有验证通过后才会提交并推送。

## 执行

在工程根目录运行，并逐项列出本次允许提交的文件：

```powershell
pwsh -NoProfile -File .\upload.ps1 -Files 'lib/src/shared/widgets/adaptive_navigation_bar.dart,test/adaptive_navigation_bar_test.dart,README.md,skill-package/flutter-app-design/references/controls-navigation.md,upload.ps1,UPLOAD.md'
```

脚本按以下顺序工作：

1. 确认当前目录是 FlutterDesign Git 根目录、当前分支是已存在的 `main`、上游是 `origin/main`、本地 `main` 与远端同步，且暂存区为空。
2. 确认 `-Files` 中的每个相对路径都存在且确有改动；验证前保存这些文件的原始字节，构建结束后逐文件比对，防止构建期间同路径被改写。
3. 运行 `command/Test-FlutterPackage.ps1`，生成并检查 package consumer、analyze、tests、dry-run 与 ZIP package。
4. 通过 `command/Invoke-FlutterClient.ps1` 构建 Windows Release 与 Android split/obfuscated Release，并检查 Windows EXE、三个 ABI APK 与 package ZIP 均存在且非空。
5. 只暂存 `-Files` 指定的路径，检查 staged diff，然后提交并推送到 `origin/main`。

它不会创建分支、stage 其他改动、创建 tag 或发布 GitHub Release。发布仍按现有流程从验证通过的同一提交单独执行。

## 验证证据

成功时输出每个门禁的 `STEP_PASS ... exit=0`、各产物的绝对路径与字节数、提交短号及 push 成功信息。失败时输出 `UPLOAD_FAILED` 和失败步骤/退出码。

## 失败与回滚

- package 门禁、Release 构建、产物检查或源码一致性检查失败：不会暂存或提交；源码和其他文件保持原样。
- 提交前发生 staging/commit 错误：脚本只从暂存区移除本次白名单路径，不撤销或删除源码。
- push 失败：已验证的本地提交保留，输出提交短号；修复网络/远端问题后运行 `git push origin main`。
- 若要撤回已推送提交，先检查该提交及后续远端历史，再用新的 revert 提交回滚；不要对共享 `main` 执行 reset/force-push。

现有 `command/gitpush.cmd` 使用全目录暂存，不适用于并发改动场景；本脚本要求显式白名单，以免夹带其他线程文件。

这里面的文本禁止更改
flutterdesign是一个组件库，本地其他项目可直接调用这里的插件 方法 技能 来做项目
注意，展示应用必须是flutter壳+我们的各种组件+官方组件和插件 模版  插件实现的应用，里面的各种逻辑必须能够直接在本地其他flutter工程直接引用package或plugin然后可以随上游自动更新，如果你改代码时发现一些东西不符这个要求，顺手做了
展示应用只是展示我们的组件，他的各种实现必须一键打包其他项目可直接简单使用
该项目通过mcp，cli能力提供material组件支持，尤其自有组件package，实现更好的material效果，通过官方能力支持文档和开源的方案以及flutter插件，快速解决 亚克力材质 多窗口方案 Windows下字体渲染大小不一问题 flutter自带的material层级色不好 桌面端顶栏自绘处理 移动端性能低下 桌面端dpi与内容缩放处理防止太像移动端应用 等等，并提供一个我们自行制作的flutter工程空白模板（已经对所有问题进行了处理）来实现更好地创建优秀flutter应用以及优秀material3ui设计，并提供一键创建自有标准页面来实现页面统一

## 开源参考与许可

液态玻璃导航参考 Han1mePlus 的集成路线，实际复用独立依赖。

- [1wc10086/Han1mePlus](https://github.com/1wc10086/Han1mePlus)（AGPL-3.0）：参考其玻璃底栏集成路线；本项目只借助同一独立玻璃库。
- [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)（MIT）：本工程 pubspec 固定 `liquid_glass_widgets: 1.11.0`，适配层委托上游 `GlassPage` / `GlassTabBar.bottom`；Han1mePlus 声明的对应版本为 `^0.27.0`。
- [flutter/flutter](https://github.com/flutter/flutter)（BSD-3-Clause）：参考 [#156464](https://github.com/flutter/flutter/issues/156464) 的输入宿主限制及官方 [Web 嵌入文档](https://github.com/flutter/website/blob/main/sites/docs/src/content/platform-integration/web/embedding-flutter-web.md)，FastStart 复用 `initializeEngine({hostElement})`，以布局视口容器承载画布，并通过标准 CSS `touch-action: pinch-zoom` 保留浏览器双指缩放。单指手势仍交给 Flutter；共享壳补齐嵌入模式缺少的键盘避让。
- 独立 Kotlin Design 工程：`D:/vibecoding/project/kotlin-design-template/skill-package/kotlin-app-design`

详细说明见 [docs/liquid-glass-upstream.md](docs/liquid-glass-upstream.md)。

## Windows 独立发布包

`upload.cmd` 构建 Windows 与 Web，再由 `tools/New-WindowsReleaseArchive.ps1` 每次重新生成归档。ZIP 根目录保留 EXE、DLL 和 `data/`，同级 `web/` 包含完整 Web 构建；`AppWebShowcaseServer` 优先读取此目录。验收须解压运行，核对本地展示服务能返回首页、bootstrap 和实际 JS/Wasm 资源。

已有稳定构建可直接打包：`pwsh -File tools/New-WindowsReleaseArchive.ps1 -DestinationPath build/package/flutter-design-windows.zip`。归档使用 [dotnet/runtime](https://github.com/dotnet/runtime)（MIT）的 `System.IO.Compression.ZipArchive` / `ZipFileExtensions`；夹具检查运行 `pwsh -File tools/Test-WindowsReleaseArchive.ps1`。

## Web 浏览器缩放

新建工程使用标准模板的 `web/index.html` 和 `AppWindowsShell`。现有工程执行 `dart run flutter_design:flutter_design_web_faststart --project-root .`，由公共 FastStart 工具统一更新启动页；应用根 builder 接入公共 `AppWindowsShell`。

启动器通过官方 `hostElement` API 把 Flutter 放入 `100vw × 100dvh` 布局容器。浏览器双指放大时，画布保持布局尺寸，避免按缩小后的可见视口再次缩小而出现留白。共享壳观察 `visualViewport`，将键盘遮挡距离与引擎已有 `viewInsets.bottom` 取较大值，保留编辑状态。此适配只在 Web 生效。更新后重新构建 Web，并把完整产物放入 Windows 发布包的 `web/`。

## 组件与模板验证

组件布局、状态和交互执行 `flutter test`。纯文件资产与归档校验使用 Dart 官方 [dart-lang/test](https://github.com/dart-lang/test)（BSD-3-Clause）：`dart test test/package_asset_parity_test.dart`，检查源文件字节、受管文件 ownership、原生插件镜像及模板 ZIP 条目。此用例使用 Dart VM 执行；断言与 Flutter 测试中的原校验相同。

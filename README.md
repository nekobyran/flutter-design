这里面的文本禁止更改
flutterdesign是一个组件库，本地其他项目可直接调用这里的插件 方法 技能 来做项目
注意，展示应用必须是flutter壳+我们的各种组件+官方组件和插件 模版  插件实现的应用，里面的各种逻辑必须能够直接在本地其他flutter工程直接引用package或plugin然后可以随上游自动更新，如果你改代码时发现一些东西不符这个要求，顺手做了
展示应用只是展示我们的组件，他的各种实现必须一键打包其他项目可直接简单使用
该项目通过mcp，cli能力提供material组件支持，尤其自有组件package，实现更好的material效果，通过官方能力支持文档和开源的方案以及flutter插件，快速解决 亚克力材质 多窗口方案 Windows下字体渲染大小不一问题 flutter自带的material层级色不好 桌面端顶栏自绘处理 移动端性能低下 桌面端dpi与内容缩放处理防止太像移动端应用 等等，并提供一个我们自行制作的flutter工程空白模板（已经对所有问题进行了处理）来实现更好地创建优秀flutter应用以及优秀material3ui设计，并提供一键创建自有标准页面来实现页面统一
kotlin与flutter两个design必须同步更改，尤其同步改控件，kotlin无需桌面端规则和flutter特有规则

## 开源参考与许可

液态玻璃导航参考 Han1mePlus 的集成路线，实际复用独立依赖。

- [1wc10086/Han1mePlus](https://github.com/1wc10086/Han1mePlus)（AGPL-3.0）：参考其玻璃底栏集成路线；本项目只借助同一独立玻璃库。
- [sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)（MIT）：本工程 pubspec 固定 `liquid_glass_widgets: 1.11.0`，适配层委托上游 `GlassPage` / `GlassTabBar.bottom`；Han1mePlus 声明的对应版本为 `^0.27.0`。
- [Kyant0/AndroidLiquidGlass](https://github.com/Kyant0/AndroidLiquidGlass)（Apache-2.0）：Kotlin 侧经 Maven 坐标 `io.github.kyant0:backdrop:1.0.6` 使用其 backdrop。
- [flutter/flutter](https://github.com/flutter/flutter)（BSD-3-Clause）：Web 缩放沿用引擎的可访问 viewport 配置，参考 [#156464](https://github.com/flutter/flutter/issues/156464) 的输入宿主限制；FastStart 通过标准 CSS `touch-action: pinch-zoom` 覆盖输入宿主及可滚动语义节点的默认禁用值，双指交给浏览器缩放，单指仍交给 Flutter。

详细说明见 [docs/liquid-glass-upstream.md](docs/liquid-glass-upstream.md)。

## Windows 独立发布包

`upload.cmd` 构建 Windows 与 Web，再由 `tools/New-WindowsReleaseArchive.ps1` 每次重新生成归档。ZIP 根目录保留 EXE、DLL 和 `data/`，同级 `web/` 包含完整 Web 构建；`AppWebShowcaseServer` 优先读取此目录。验收须解压运行，核对本地展示服务能返回首页、bootstrap 和实际 JS/Wasm 资源。

已有稳定构建可直接打包：`pwsh -File tools/New-WindowsReleaseArchive.ps1 -DestinationPath build/package/flutter-design-windows.zip`。归档使用 [dotnet/runtime](https://github.com/dotnet/runtime)（MIT）的 `System.IO.Compression.ZipArchive` / `ZipFileExtensions`；夹具检查运行 `pwsh -File tools/Test-WindowsReleaseArchive.ps1`。

## Web 浏览器缩放

新建工程使用标准模板的 `web/index.html`。现有工程执行 `dart run flutter_design:flutter_design_web_faststart --project-root .`，由公共 FastStart 工具统一更新启动页。它保留 Flutter 引擎的 viewport 设置，允许浏览器原生双指缩放，Flutter 列表仍接收单指滚动。更新后重新构建 Web，并把完整产物放入 Windows 发布包的 `web/`。

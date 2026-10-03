# FlutterDesign 组件索引

选择控件前先读取 `component_index.json`。当索引列出 FlutterDesign 自有组件时，优先直接通过 `package:flutter_design/flutter_design.dart` 使用公共 API，不要复制 `assets/` 源码，也不要在技能文本或业务页面重新描述组件内部几何、动画时长、构造实现或默认参数。只有组件未覆盖的普通列表、表单、滑块、菜单、`NavigationBar` 内部实现等场景才直接使用 Material 标准控件；被自有组件替换的 Material 弹窗、旧底栏或系统文件选择入口不得作为并列推荐。

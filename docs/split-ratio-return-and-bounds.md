# 主从比例条：返回状态与完整比例范围

## 当前实现

- `AppVerticalSplitRatioHandle` 默认范围为 1/7～6/7，即左右 pane 1:6～6:1。
- 路由覆盖与返回清除拖动、键盘高亮、hover 和越界位移。鼠标未移动时的合成 enter，以及恢复的焦点，都不会把条再次放大。实际鼠标移动恢复 hover；Left/Right/Home/End 才激活键盘调整，Esc 等未处理键不激活。
- 松手后保持 4dp；拖动仍为 1:1，越界仅有 20% 视觉阻尼、24dp 限幅和现有弹簧回位。
- 标准并列布局先扣除 24dp 拖动命中区再计算 pane 比例；侧边栏上下文型的拖动区覆盖在边界上，不扣除布局宽度。非可调布局保留原始默认宽度；可调布局不再受默认固定像素上限限制，产品仍可显式传入宽度上下限。
- 设置页移除 304～500dp 二次限制，记忆实际提交宽度。公共 `AppMasterDetailContentViewport` 在窄 pane 内提供横向滚动，设置主内容最小 200dp、详情内容最小 320dp；pane 的实际比例不受影响，纵向控制器与子树状态仍保留。
- Kotlin `AdaptiveSplitHandle` 同步范围、只响应已处理键的激活和生命周期恢复状态清理。调用方使用当前页面的 lifecycle owner。

## README 结构符合情况

修复落在 public Flutter package 组件与 Kotlin widget asset。展示设置页只组合公共视口、公共比例布局和官方 ListTile/RadioListTile/SwitchListTile。Flutter asset 与空白模板同步；组件索引登记公共内容视口。新项目按 Flutter Design 初始化和 manifest 更新即可继承；普通 flutter create 本身不包含这些修复。

## 开源依据

参考 [toshiaki-h/split_view](https://github.com/toshiaki-h/split_view) 的 grip-excluded extent 与 normalized pane weight 计算。保留本 package 已验证的手势识别、动画与弹簧语义。

## 验证

- 鼠标保持原位，连续两次 push/pop 后实际 bar 宽为 4dp；再移动鼠标恢复 8dp hover，调整键恢复 12dp active；Esc 无效。
- 两种公共主从布局和两种真实展示页实际 pane 宽度达到 1:6、6:1。
- 设置页在 920dp 最小横屏断点完成两端调整和松手提交，无 RenderFlex/ListTile overflow。
- Kotlin fixture `:app:compileDebugKotlin` 成功；技能 verifier 成功；合并后 Flutter analyze 无问题。
- 合并后 Windows Release 构建成功。独立消费者打包成功：`build/package/flutter_design-1.3.1+38.zip`。

## 交付状态

候选版本 1.3.1+38，模板 v19。已经合并 origin/main 的 1.3.0 展示分类、插件方案区及公共标准设置组件，同时保留共享亚克力控制器和标准标题修复，并加入自有锚定下拉框的原位卡片形变与逐项渐显。Android 最终版本构建、Windows 实机视觉验证、GitHub 正式 Release 尚需最终确认；不把编译/Widget test 当作实机视觉证据。

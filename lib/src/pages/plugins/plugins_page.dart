import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../catalog/showcase_catalog.dart';

class PluginsPage extends StatelessWidget {
  const PluginsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppPageHeader(
          title: '插件 / 解决办法',
          subtitle: '汇总亚克力材质、自绘顶栏、桌面 DPI、Web 启动与 Material 层级问题',
        ),
        Expanded(
          child: ShowcaseCatalogGrid(
            gridKey: const ValueKey('plugins-catalog-grid'),
            itemCount: solutionCatalog.length,
            itemBuilder: (context, index) {
              final entry = solutionCatalog[index];
              return ShowcaseCatalogCard(
                cardKey: ValueKey('plugin-card-${entry.id}'),
                icon: entry.icon,
                title: entry.title,
                subtitle: entry.summary,
                badge: entry.badge,
                actionLabel: '查看解决办法',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => _SolutionDetailPage(entry: entry),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SolutionDetailPage extends StatelessWidget {
  const _SolutionDetailPage({required this.entry});

  final _SolutionEntry entry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AppPageHeader(title: entry.title, subtitle: entry.summary),
          Expanded(
            child: ListView(
              key: PageStorageKey('solution-${entry.id}'),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
              children: [
                _SolutionSection(
                  title: '问题',
                  icon: Icons.report_problem_outlined,
                  child: Text(entry.problem),
                ),
                _SolutionSection(
                  title: '解决办法',
                  icon: Icons.build_circle_outlined,
                  child: Text(entry.solution),
                ),
                _SolutionSection(
                  title: '关键代码位置',
                  icon: Icons.code_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final path in entry.codeLocations)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: SelectableText(
                                path,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontFamily: 'monospace'),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _SolutionSection(
                  title: '相关插件与能力',
                  icon: Icons.extension_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final plugin in entry.plugins)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _PluginRow(plugin: plugin),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SolutionSection extends StatelessWidget {
  const _SolutionSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DefaultTextStyle.merge(
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _PluginRow extends StatelessWidget {
  const _PluginRow({required this.plugin});

  final _RelatedPlugin plugin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plugin.name,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                plugin.description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ShowcaseCatalogBadge(label: plugin.kind),
      ],
    );
  }
}

class _SolutionEntry {
  const _SolutionEntry({
    required this.id,
    required this.icon,
    required this.title,
    required this.summary,
    required this.badge,
    required this.problem,
    required this.solution,
    required this.codeLocations,
    required this.plugins,
  });

  final String id;
  final IconData icon;
  final String title;
  final String summary;
  final String badge;
  final String problem;
  final String solution;
  final List<String> codeLocations;
  final List<_RelatedPlugin> plugins;
}

class _RelatedPlugin {
  const _RelatedPlugin({
    required this.name,
    required this.kind,
    required this.description,
  });

  final String name;
  final String kind;
  final String description;
}

const solutionCatalog = <_SolutionEntry>[
  _SolutionEntry(
    id: 'acrylic-material',
    icon: Icons.blur_on_rounded,
    title: '亚克力 / Mica 材质',
    summary: '让 Windows 窗口真实透出桌面模糊，同时保证内容 surface 可读',
    badge: '已内置',
    problem:
        'Windows 背景材质不显示、启用后整页发灰，或 Flutter 透明层与 DWM 背景刷叠加成实色；高对比度、远程桌面和 composition 不可用时还可能直接失去可读性。',
    solution:
        '原生层只请求一次 backdrop，并先清除 DWM 系统背景刷；只有原生返回成功后，Flutter 根背景和 scaffold 才切换为透明。导航、卡片、菜单、弹窗和输入面继续使用不透明 Material surface，失败时统一回退到不透明模式。',
    codeLocations: [
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
      'lib/src/shared/platform/app_windows_backdrop_platform.dart',
      'lib/src/shared/widgets/app_acrylic_material.dart',
      'lib/src/theme/app_theme.dart',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'flutter_acrylic',
        kind: '参考方案',
        description:
            '用于核对 SetWindowCompositionAttribute 与 Acrylic blur-behind 的接入方式。',
      ),
      _RelatedPlugin(
        name: 'dwm',
        kind: '参考方案',
        description: '用于核对 DWM backdrop、圆角与系统材质能力探测。',
      ),
      _RelatedPlugin(
        name: 'bitsdojo_window',
        kind: '参考方案',
        description: '用于核对自定义窗口框架与原生窗口生命周期。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'custom-titlebar',
    icon: Icons.web_asset_rounded,
    title: '桌面端自绘顶栏',
    summary: '去除旧式非客户区，标题、拖拽与命中区域统一由应用控制',
    badge: '已内置',
    problem: 'Windows 默认标题栏会留下旧式边框、双标题栏、错误的拖拽/缩放命中区，内容也无法从窗口顶部连续绘制。',
    solution:
        '保留标准可缩放窗口语义，在原生层抑制可见 caption/frame 绘制；Flutter 只绘制透明 caption overlay，原生层继续负责拖拽、双击最大化、系统菜单和 resize hit-test。页面背景从 y=0 铺满，交互内容由共享页面头消费一次安全区。',
    codeLocations: [
      'plugin/flutter_design_windows/windows/flutter_design_windows_plugin.cpp',
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
      'lib/src/shared/window_chrome.dart',
      'lib/src/shared/windows_app_shell.dart',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'bitsdojo_window',
        kind: '参考方案',
        description: '提供自定义 frame 和标题栏 ownership 的成熟参考模式。',
      ),
      _RelatedPlugin(
        name: 'dwm',
        kind: '参考方案',
        description: '用于系统标题栏属性、圆角和 backdrop 的原生契约对照。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'windows-text-dpi',
    icon: Icons.text_fields_rounded,
    title: 'Windows 字体与 DPI',
    summary: '修复 CJK 字体回退、标题字形差异与跨显示器缩放跳动',
    badge: '已内置',
    problem: '中文 fallback 不一致会让字号看起来忽大忽小；DPI 变化时若在页面里补偿缩放，会出现命中区、标题栏和内容像素错位。',
    solution:
        '字体只通过 fontFamilyFallback 补充微软雅黑，标题字形使用 Segoe Fluent/MDL2，不改变字号、字重和行高。DPI 使用 Flutter/Win32 helper 做逻辑与物理像素转换，处理 WM_DPICHANGED 推荐矩形，并对 route 平移做像素对齐。',
    codeLocations: [
      'lib/src/theme/app_theme.dart',
      'lib/src/shared/window_chrome.dart',
      'lib/src/theme/app_page_transitions.dart',
      'plugin/flutter_design_windows/windows/window_chrome_host.cpp',
      'plugin/flutter_design_windows/windows/windows_shell_contract.h',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'Win32 DPI APIs + Flutter engine',
        kind: '平台能力',
        description: '使用官方逻辑/物理像素 helper，不额外引入字体或 DPI 缩放插件。',
      ),
      _RelatedPlugin(
        name: 'bitsdojo_window',
        kind: '参考方案',
        description: '用于核对窗口 DPI 变化事件和原生窗口几何的同步顺序。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'material-surface-hierarchy',
    icon: Icons.layers_outlined,
    title: 'Material 表面层级色',
    summary: '用语义 ColorScheme 角色替代旧 surfaceVariant 和截图色',
    badge: '已内置',
    problem:
        'Flutter Material 3 的 surfaceVariant 已过时，页面若硬编码截图色或重复叠卡片，导航、内容、菜单和弹窗会失去一致的层级关系。',
    solution:
        '统一使用 surface、surfaceContainerLow、surfaceContainer、surfaceContainerHigh 与 ThemeExtension；导航和主从 pane 只通过 surface 层级、选中状态与留白区分，不添加分割线或页面私有颜色。',
    codeLocations: [
      'lib/src/theme/app_theme.dart',
      'lib/src/theme/app_ui_tokens.dart',
      'lib/src/shared/widgets/adaptive_navigation_bar.dart',
      'lib/src/shared/widgets/adaptive_master_detail_layout.dart',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'dynamic_color',
        kind: '已接入',
        description: '提供 Android 12+ 系统动态色，并补齐新版 surface 容器角色。',
      ),
      _RelatedPlugin(
        name: 'Material 3 ColorScheme',
        kind: '官方能力',
        description: '所有表面角色直接来自 Flutter 官方 ColorScheme 语义。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'dynamic-color',
    icon: Icons.palette_outlined,
    title: '系统动态取色',
    summary: 'Android 12+ 直接采用 OS 调色板，不改写系统给出的颜色角色',
    badge: '已接入',
    problem: '从 seed 重新推导系统动态色会让页面色相偏移；旧版 dynamic_color 又可能缺少新 surface 角色。',
    solution:
        '使用兼容当前 Material 类型的 dynamic_color 1.9 系列，收到 OS 调色板后原样采用；亮暗模式、高对比度和桌面材质统一从同一 ColorScheme 派生。',
    codeLocations: [
      'pubspec.yaml',
      'lib/src/app.dart',
      'lib/src/theme/app_theme.dart',
      'docs/material-surface-contract.md',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'dynamic_color ^1.9.0',
        kind: '已接入',
        description: '读取 Android 12+ 动态色，并保持 Flutter 内置 Material 类型兼容。',
      ),
      _RelatedPlugin(
        name: 'material_color_utilities',
        kind: '测试依赖',
        description: '测试中构造真实 core palette，验证主题采用路径。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'mobile-web-gestures',
    icon: Icons.pinch_rounded,
    title: '移动 Web 缩放与换向',
    summary: '保留浏览器双指缩放，同时让单指拖动继续归 Flutter 处理',
    badge: '已内置',
    problem:
        'Flutter 引擎默认在宿主元素上使用 touch-action: none，导致手机网页无法双指缩放；粗暴允许全部浏览器手势又会抢走 Flutter 的单指拖动。',
    solution:
        'FastStart 生成的 HTML shell 使用 touch-action: pinch-zoom，只把双指缩放交还浏览器；单指 pan 继续由 Flutter canvas 处理。设备类别集中从 User-Agent 解析，换向时不重建业务状态。',
    codeLocations: [
      'lib/src/tooling/web_faststart_template.dart',
      'lib/src/shared/platform/app_platform_profile.dart',
      'lib/src/shared/platform/web_user_agent_web.dart',
      'web/index.html',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'Flutter Web engine',
        kind: '官方能力',
        description: 'Canvas 继续处理单指手势，宿主 CSS 负责恢复浏览器 pinch zoom。',
      ),
      _RelatedPlugin(
        name: 'AppWebDeviceClass',
        kind: '包内组件',
        description: '集中解析浏览器 UA，避免导航、页面和主题各自复制设备判断。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'web-faststart',
    icon: Icons.bolt_rounded,
    title: 'Flutter Web FastStart',
    summary: '先绘制无依赖 HTML shell，再无阻塞预加载并交接 Flutter 首帧',
    badge: '已内置',
    problem: '发布版 Web 冷启动会先经历白屏，bootstrap 额外请求和阻塞式资源等待还会把 Flutter 首帧继续往后推。',
    solution:
        '内联 flutter_bootstrap.js，提前绘制 HTML shell，关键资源只预热不阻塞 runApp；flutter-first-frame 后下一帧移除 shell。优化器只管理标记过的 head/bootstrap 区域，不覆盖未知业务逻辑。',
    codeLocations: [
      'lib/src/tooling/flutter_web_faststart_optimizer.dart',
      'lib/src/tooling/web_faststart_template.dart',
      'lib/src/runtime/flutter_web_faststart_runtime.dart',
      'lib/web_faststart.dart',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'flutter_web_preloader',
        kind: '参考方案',
        description: '借鉴关键资源预热思路，不复制其归档 API 或 AssetManifest 内部实现。',
      ),
      _RelatedPlugin(
        name: 'flutter_design_web_faststart',
        kind: '包内 CLI',
        description: '通过 dart run 或 MCP 动作直接优化宿主工程。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'liquid-glass',
    icon: Icons.water_drop_outlined,
    title: '液态玻璃底栏',
    summary: '折射、高光与 lens 分层，同时保留 Material 降级路径',
    badge: '已接入',
    problem: '直接依赖不稳定的玻璃效果会造成平台差异、性能抖动和上游 API 破坏；纯 Material 表面又缺少折射感。',
    solution:
        'AppLiquidGlassBottomBar 复用 Han1mePlus 同款 MIT liquid_glass_widgets 的 GlassTabBar.bottom；AppLiquidGlassPage 常驻挂载真实页面作为玻璃采样底景，业务只传导航状态与回调。',
    codeLocations: [
      'pubspec.yaml',
      'lib/src/shared/widgets/app_liquid_glass_bottom_bar.dart',
      'docs/liquid-glass-upstream.md',
      'test/liquid_glass_bottom_bar_test.dart',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'liquid_glass_widgets 1.11.0',
        kind: '已接入',
        description: 'MIT 开源玻璃底栏，负责渲染、交互、键盘与无障碍；调用面由公共组件封装。',
      ),
      _RelatedPlugin(
        name: 'Material surface fallback',
        kind: '包内能力',
        description: '无玻璃能力或减少透明度时保持可读的 Material 底栏。',
      ),
    ],
  ),
  _SolutionEntry(
    id: 'standard-template',
    icon: Icons.inventory_2_outlined,
    title: '标准模板传播',
    summary: '只更新模板管理的壳层文件，不碰项目身份、签名和业务页面',
    badge: '已内置',
    problem: '把整套模板直接覆盖到已初始化工程会破坏项目名称、签名、业务页面和构建缓存；漏掉壳层更新又会让新旧工程契约分叉。',
    solution:
        'standard_template_manifest.json 使用明确 allowlist 管理 theme、shell、escape、platform 和标准控件文件；更新脚本只复制清单内文件，永不复制 receipt、签名材料、项目身份、业务页面或 .dart_tool。',
    codeLocations: [
      'skill-package/flutter-app-design/standard_template_manifest.json',
      'skill-package/flutter-app-design/tools/update_standard_template.ps1',
      'skill-package/flutter-app-design/templates/initialized_blank_flutter/.flutter-app-design-template.json',
    ],
    plugins: [
      _RelatedPlugin(
        name: 'flutter_design package',
        kind: '包内能力',
        description: '业务工程直接依赖 package，模板只负责初始化与共享壳层传播。',
      ),
      _RelatedPlugin(
        name: 'MCP / CLI',
        kind: '包内能力',
        description: '通过统一动作初始化工程、更新模板和优化 Web 启动。',
      ),
    ],
  ),
];

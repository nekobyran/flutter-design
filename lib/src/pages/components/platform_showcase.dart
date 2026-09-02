import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../shared/widgets/showcase_section.dart';
import '../../theme/app_ui_tokens.dart';
import 'showcase_list.dart';

class PlatformShowcase extends StatelessWidget {
  const PlatformShowcase({super.key});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final platform = Theme.of(context).platform;
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '当前运行平台',
          child: DemoSurface(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                Chip(
                  avatar: Icon(_platformIcon(platform), size: 18),
                  label: Text(kIsWeb ? 'Web · $platform' : '$platform'),
                ),
                Chip(
                  label: Text(
                    '${media.size.width.round()} × ${media.size.height.round()} dp',
                  ),
                ),
                Chip(
                  label: Text(
                    'DPR ${media.devicePixelRatio.toStringAsFixed(2)}',
                  ),
                ),
                Chip(
                  label: Text(media.disableAnimations ? '减少动态：开' : '减少动态：关'),
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: 'Windows 桌面规范',
          child: DemoSurface(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: const [
                _CapabilityTile(
                  icon: Icons.web_asset_rounded,
                  title: '32dp 自绘顶栏与原生命中区',
                  body:
                      'Windows 样式移除 WS_CAPTION；正文从 y=0 真实铺到窗口顶端，透明 32dp 自绘顶栏 overlay 其上并注入同高安全区，不绘制底部分割线；缩放边缘 → 系统按钮 → Flutter 交互 → 拖动空白 → 客户区，并保留 Snap、系统菜单和双击最大化。',
                  status: '实时实现',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.aspect_ratio_rounded,
                  title: '1301×855dp 默认窗口',
                  body: '参考 Animeko 桌面默认数据；屏幕可用区域不足时限制到可用尺寸，用户调整后的尺寸由业务按需持久化。',
                  status: '原生入口',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.keyboard_alt_outlined,
                  title: 'Esc、右键与键盘上下文菜单',
                  body: 'Esc 一次消费一层且根路由停止；右键/Menu/Shift+F10 与移动长按共享业务动作。',
                  status: '可操作',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.blur_on_rounded,
                  title: 'Acrylic / backdrop 能力边界',
                  body:
                      '只有原生初始化成功才持久化；高对比度、远程桌面或 composition 不可用时恢复不透明 surface。',
                  status: '规范展示',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.font_download_outlined,
                  title: '字体与 glyph 回退',
                  body: '主题、DPI、语言变化后验证；中文缺字集中回退 Microsoft YaHei，不改变排版度量。',
                  status: '规范展示',
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: 'Windows 尺寸令牌',
          child: DemoSurface(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: const [
                _Metric(
                  label: '顶栏',
                  value: '${AppUiTokens.windowsTitleBarHeight}dp',
                ),
                _Metric(
                  label: '按钮',
                  value: '${AppUiTokens.windowsCaptionButtonWidth}dp',
                ),
                _Metric(
                  label: '最小宽',
                  value: '${AppUiTokens.windowsMinimumWidth}dp',
                ),
                _Metric(
                  label: '最小高',
                  value: '${AppUiTokens.windowsMinimumHeight}dp',
                ),
                _Metric(
                  label: '默认宽',
                  value: '${AppUiTokens.windowsDefaultWidth}dp',
                ),
                _Metric(
                  label: '默认高',
                  value: '${AppUiTokens.windowsDefaultHeight}dp',
                ),
              ],
            ),
          ),
        ),
        const ShowcaseSection(
          title: 'Android 移动规范',
          child: DemoSurface(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                _CapabilityTile(
                  icon: Icons.fullscreen_rounded,
                  title: 'Edge-to-edge 与 SafeArea',
                  body: '背景延伸到状态栏；标题、按钮和列表首项留在顶部安全区，底栏截止在系统导航栏上方。',
                  status: '实时实现',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.speed_rounded,
                  title: '90/120Hz 高刷',
                  body: '随显示器、前后台与窗口变化重选刷新率；测试覆盖 60Hz 与至少一个高刷模式。',
                  status: '验收规范',
                ),
                Divider(height: 1),
                _CapabilityTile(
                  icon: Icons.verified_outlined,
                  title: '交付使用 profile/release',
                  body: 'debug 只用于热重载与断点，截图、性能与真机验收以 profile/release 为准。',
                  status: '构建规范',
                ),
              ],
            ),
          ),
        ),
        const ShowcaseSection(
          title: 'Flutter / Rust 分层',
          child: DemoSurface(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.flutter_dash_rounded),
                  title: Text('Flutter'),
                  subtitle: Text('UI、主题、导航、动效、输入接线与瞬时状态'),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.memory_rounded),
                  title: Text('Rust shared core'),
                  subtitle: Text('协议、下载、解析、校验、转换、存储与算法'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  IconData _platformIcon(TargetPlatform platform) => switch (platform) {
    TargetPlatform.windows => Icons.desktop_windows_rounded,
    TargetPlatform.android => Icons.android_rounded,
    _ => Icons.devices_rounded,
  };
}

class _CapabilityTile extends StatelessWidget {
  const _CapabilityTile({
    required this.icon,
    required this.title,
    required this.body,
    required this.status,
  });

  final IconData icon;
  final String title;
  final String body;
  final String status;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(body),
      trailing: Chip(label: Text(status)),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

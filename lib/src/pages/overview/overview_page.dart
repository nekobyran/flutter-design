import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/showcase_section.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key, required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(
          child: AppPageHeader(
            title: 'Luma UI Lab',
            subtitle: '一套可直接复用的 Material 3 自适应界面模板',
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 48),
          sliver: SliverList.list(
            children: [
              _HeroPanel(onExplore: onExplore),
              const SizedBox(height: 32),
              ShowcaseSection(
                title: '设计原则',
                description: '同一棵 Widget Tree，为桌面与移动端选择合适的呈现方式。',
                child: ResponsiveWrap(
                  children: const [
                    _PrincipleTile(
                      icon: Icons.grid_view_rounded,
                      title: '自适应布局',
                      body: '840dp 断点切换 NavigationRail 与 NavigationBar。',
                    ),
                    _PrincipleTile(
                      icon: Icons.contrast_rounded,
                      title: '语义色彩',
                      body: '所有界面颜色都来自 ColorScheme，不写死截图色。',
                    ),
                    _PrincipleTile(
                      icon: Icons.motion_photos_off_rounded,
                      title: '尊重动态偏好',
                      body: '关闭动画时，状态即时抵达且语义反馈保持完整。',
                    ),
                  ],
                ),
              ),
              ShowcaseSection(
                title: '状态样板',
                child: ResponsiveWrap(
                  children: const [
                    _StatusTile(
                      label: '就绪',
                      value: '47',
                      detail: '规范条目',
                      icon: Icons.check_circle_outline_rounded,
                    ),
                    _StatusTile(
                      label: '覆盖',
                      value: '2',
                      detail: '目标平台',
                      icon: Icons.devices_rounded,
                    ),
                    _StatusTile(
                      label: '主题',
                      value: '6',
                      detail: '种子色方案',
                      icon: Icons.color_lens_outlined,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.onExplore});
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 260),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primaryContainer, scheme.tertiaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final copy = Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '从设计系统到真实界面',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '浏览响应式页面、交互状态与主题配置，把范例复制到你的下一个 Flutter 项目。',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onExplore,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('探索组件'),
              ),
            ],
          );
          final art = Icon(
            Icons.auto_awesome_mosaic_rounded,
            size: compact ? 72 : 132,
            color: scheme.onTertiaryContainer.withValues(alpha: .85),
          );
          return compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [art, const SizedBox(height: 20), copy],
                )
              : Row(
                  children: [
                    Expanded(flex: 3, child: copy),
                    const SizedBox(width: 24),
                    Expanded(child: Center(child: art)),
                  ],
                );
        },
      ),
    );
  }
}

class _PrincipleTile extends StatelessWidget {
  const _PrincipleTile({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Icon(icon, color: scheme.onSecondaryContainer),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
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

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });
  final String label;
  final String value;
  final String detail;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    detail,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

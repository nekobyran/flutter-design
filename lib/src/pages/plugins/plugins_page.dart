import 'package:flutter/material.dart';

import '../../shared/catalog/app_solution_catalog.dart';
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
            itemCount: appSolutionCatalog.length,
            itemBuilder: (context, index) {
              final entry = appSolutionCatalog[index];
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

  final AppSolutionEntry entry;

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

  final AppRelatedPlugin plugin;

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

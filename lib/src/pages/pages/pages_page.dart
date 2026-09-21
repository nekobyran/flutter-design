import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';

import '../settings/settings_page.dart';
import 'workspace_tabs_page.dart';

class PagesPage extends StatelessWidget {
  const PagesPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.backdropRequested = false,
    this.backdropEffective = false,
    this.backdropSupported = false,
    this.backdropReason = 'disabled',
    this.onBackdropChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool backdropRequested;
  final bool backdropEffective;
  final bool backdropSupported;
  final String backdropReason;
  final ValueChanged<bool>? onBackdropChanged;

  @override
  Widget build(BuildContext context) {
    final workspaceAvailable =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.windows;
    return Column(
      children: [
        const AppPageHeader(title: '标准页面', subtitle: '标准页面骨架与真实导航行为'),
        Expanded(
          child: ListView(
            key: const PageStorageKey('standard-pages-catalog'),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
            children: [
              _PageTemplateTile(
                key: const ValueKey('standard-settings-page-entry'),
                icon: Icons.settings_outlined,
                title: '标准设置页面',
                subtitle: '宽屏主从并列；紧凑屏进入独立分区页面并保留返回语义',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsPage(
                      themeMode: themeMode,
                      onThemeModeChanged: onThemeModeChanged,
                      backdropRequested: backdropRequested,
                      backdropEffective: backdropEffective,
                      backdropSupported: backdropSupported,
                      backdropReason: backdropReason,
                      onBackdropChanged: onBackdropChanged,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PageTemplateTile(
                icon: Icons.view_list_outlined,
                title: '标准列表页面',
                subtitle: '统一标题、内容留白、列表状态与页面级操作位置',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const _StandardListPage(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PageTemplateTile(
                icon: Icons.article_outlined,
                title: '标准详情页面',
                subtitle: '真实独立页面；使用全局独立页面 shared-axis / fade-through 转场',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const _StandardDetailPage(),
                  ),
                ),
              ),
              if (workspaceAvailable) ...[
                const SizedBox(height: 12),
                _PageTemplateTile(
                  key: const ValueKey('workspace-tabs-page-entry'),
                  icon: Icons.tab_rounded,
                  title: '标签页 / 多窗口工作区',
                  subtitle: '拖拽重排、拖出独立窗口、保留会话并可重新附加',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const WorkspaceTabsPage(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PageTemplateTile extends StatelessWidget {
  const _PageTemplateTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: FdSurfaceTheme.of(context).containerLow,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Icon(icon, size: 28, color: scheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _StandardListPage extends StatelessWidget {
  const _StandardListPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: '标准列表页面',
              subtitle: '独立页面示例',
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                itemCount: 12,
                itemBuilder: (context, index) => ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text('列表项目 ${index + 1}'),
                  subtitle: const Text('使用 Material ListTile，不额外套卡片。'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StandardDetailPage extends StatelessWidget {
  const _StandardDetailPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: '标准详情页面',
              subtitle: '页面拥有独立 Back/Pop 语义',
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
                children: [
                  Text(
                    '内容标题',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  const Text('这是标准独立详情页面。它使用应用级页面转场，而不是把同路由内容切换动画误用为页面导航。'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

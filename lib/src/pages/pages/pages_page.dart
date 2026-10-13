import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart'
    show AppTextScalePreferences;

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_settings_page.dart';
import '../../shared/widgets/app_toast.dart';
import '../catalog/control_catalog.dart';
import '../catalog/control_test_page.dart';
import '../catalog/showcase_catalog.dart';
import '../settings/settings_page.dart';

class PagesPage extends StatelessWidget {
  const PagesPage({
    super.key,
    required this.themeMode,
    this.showNavigationTitle = true,
    this.acrylicMaterialEnabled = true,
    this.acrylicMaterialAvailable = false,
    required this.onThemeModeChanged,
    this.onShowNavigationTitleChanged,
    this.onAcrylicMaterialChanged,
    this.textPreferences,
  });

  final ThemeMode themeMode;
  final bool showNavigationTitle;
  final bool acrylicMaterialEnabled;
  final bool acrylicMaterialAvailable;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool>? onShowNavigationTitleChanged;
  final ValueChanged<bool>? onAcrylicMaterialChanged;
  final AppTextScalePreferences? textPreferences;

  @override
  Widget build(BuildContext context) {
    final entries = <_PageCatalogEntry>[
      _PageCatalogEntry(
        cardKey: const ValueKey('standard-settings-page-entry'),
        icon: Icons.settings_outlined,
        title: '标准设置页面',
        englishName: 'Master-detail Settings',
        subtitle: '宽屏主从并列；紧凑屏进入独立分区页面并保留返回语义',
        pageBuilder: (_) => SettingsPage(
          textPreferences: textPreferences,
          themeMode: themeMode,
          showNavigationTitle: showNavigationTitle,
          acrylicMaterialEnabled: acrylicMaterialEnabled,
          acrylicMaterialAvailable: acrylicMaterialAvailable,
          onThemeModeChanged: onThemeModeChanged,
          onShowNavigationTitleChanged: onShowNavigationTitleChanged,
          onAcrylicMaterialChanged: onAcrylicMaterialChanged,
        ),
      ),
      const _PageCatalogEntry(
        cardKey: ValueKey('standard-settings-page-2-entry'),
        icon: Icons.tune_rounded,
        title: '标准设置页面 2',
        englishName: 'AppSettingsPage',
        subtitle: '一级分类标签栏切换；右侧保存与确认恢复默认',
        pageBuilder: _buildSettingsPage2,
      ),
      _PageCatalogEntry(
        cardKey: const ValueKey('standard-list-page-entry'),
        icon: Icons.view_list_outlined,
        title: '标准列表页面',
        englishName: 'Standard List Page',
        subtitle: '统一标题、内容留白、列表状态与页面级操作位置',
        pageBuilder: (_) => const _StandardListPage(),
      ),
      _PageCatalogEntry(
        cardKey: const ValueKey('standard-empty-page-entry'),
        icon: Icons.article_outlined,
        title: '标准空页面',
        englishName: 'Blank Page',
        subtitle: '真实独立页面；使用全局独立页面 shared-axis / fade-through 转场',
        pageBuilder: (_) => const _StandardEmptyPage(),
      ),
      for (final definition in controlCatalogForArea(ControlShowcaseArea.pages))
        _PageCatalogEntry.fromDefinition(definition),
    ];

    return Column(
      children: [
        const AppPageHeader(title: '标准页面', subtitle: '标准页面骨架、完整页面控件与真实导航行为'),
        Expanded(
          child: ShowcaseCatalogGrid(
            gridKey: const ValueKey('page-catalog-grid'),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return ShowcaseCatalogCard(
                cardKey: entry.cardKey,
                icon: entry.icon,
                title: entry.title,
                englishName: entry.englishName,
                subtitle: entry.subtitle,
                owned: entry.owned,
                actionLabel: entry.owned ? '打开页面' : '打开',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: entry.pageBuilder),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PageCatalogEntry {
  const _PageCatalogEntry({
    required this.cardKey,
    required this.icon,
    required this.title,
    this.englishName,
    required this.subtitle,
    required this.pageBuilder,
    this.owned = true,
  });

  factory _PageCatalogEntry.fromDefinition(ControlDefinition definition) {
    return _PageCatalogEntry(
      cardKey: ValueKey('page-card-${definition.id}'),
      icon: definition.icon,
      title: definition.title,
      englishName: definition.englishName,
      subtitle: definition.subtitle,
      owned: definition.owned,
      pageBuilder: (_) => ControlTestPage(definition: definition),
    );
  }

  final Key cardKey;
  final IconData icon;
  final String title;
  final String? englishName;
  final String subtitle;
  final bool owned;
  final WidgetBuilder pageBuilder;
}

Widget _buildSettingsPage2(BuildContext context) {
  return const _StandardSettingsPage2Demo();
}

class _StandardSettingsPage2Demo extends StatefulWidget {
  const _StandardSettingsPage2Demo();

  @override
  State<_StandardSettingsPage2Demo> createState() =>
      _StandardSettingsPage2DemoState();
}

class _StandardSettingsPage2DemoState
    extends State<_StandardSettingsPage2Demo> {
  ThemeMode _themeMode = ThemeMode.system;
  bool _showNavigationTitle = true;
  bool _reduceMotion = false;
  bool _highContrast = false;

  void _save() {
    AppToastScope.of(context).show(message: '设置已保存');
  }

  void _restoreDefaults() {
    setState(() {
      _themeMode = ThemeMode.system;
      _showNavigationTitle = true;
      _reduceMotion = false;
      _highContrast = false;
    });
    AppToastScope.of(context).show(message: '已恢复默认设置');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppSettingsPage(
        categories: [
          AppSettingsCategory(
            label: '外观',
            sections: [
              AppSettingsSection(
                title: '主题模式',
                children: [
                  RadioGroup<ThemeMode>(
                    groupValue: _themeMode,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _themeMode = value);
                    },
                    child: const Column(
                      children: [
                        RadioListTile(
                          value: ThemeMode.system,
                          title: Text('跟随系统'),
                          subtitle: Text('自动匹配设备的亮暗模式'),
                        ),
                        RadioListTile(
                          value: ThemeMode.light,
                          title: Text('亮色'),
                        ),
                        RadioListTile(value: ThemeMode.dark, title: Text('暗色')),
                      ],
                    ),
                  ),
                ],
              ),
              AppSettingsSection(
                title: '显示',
                children: [
                  SwitchListTile(
                    value: _showNavigationTitle,
                    onChanged: (value) =>
                        setState(() => _showNavigationTitle = value),
                    title: const Text('显示软件标题'),
                    subtitle: const Text('侧栏顶部保留应用名称'),
                  ),
                ],
              ),
            ],
          ),
          AppSettingsCategory(
            label: '动效',
            sections: [
              AppSettingsSection(
                title: '动态效果',
                children: [
                  SwitchListTile(
                    value: _reduceMotion,
                    onChanged: (value) => setState(() => _reduceMotion = value),
                    title: const Text('减少动态效果'),
                    subtitle: const Text('取消位移、缩放和交错延迟'),
                  ),
                ],
              ),
            ],
          ),
          AppSettingsCategory(
            label: '无障碍',
            sections: [
              AppSettingsSection(
                title: '视觉',
                children: [
                  SwitchListTile(
                    value: _highContrast,
                    onChanged: (value) => setState(() => _highContrast = value),
                    title: const Text('高对比度'),
                    subtitle: const Text('增强正文与状态边界'),
                  ),
                ],
              ),
            ],
          ),
          const AppSettingsCategory(
            label: '关于',
            sections: [
              AppSettingsSection(
                title: 'Luma UI Lab',
                children: [
                  ListTile(
                    title: Text('Material 3 自适应 UI 展示模板'),
                    subtitle: Text('Flutter shared UI · Windows + Android'),
                  ),
                  ListTile(title: Text('版本'), trailing: Text('1.0.0')),
                ],
              ),
            ],
          ),
        ],
        onSave: _save,
        onRestoreDefaults: _restoreDefaults,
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

class _StandardEmptyPage extends StatelessWidget {
  const _StandardEmptyPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: '标准空页面',
              subtitle: '自带 AppPageHeader 的空内容页面',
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

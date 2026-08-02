import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _section = 0;
  bool _reduceMotionPreview = false;
  bool _highContrastPreview = false;

  static const _sections = [
    (icon: Icons.palette_outlined, title: '外观', subtitle: '主题、颜色与显示密度'),
    (icon: Icons.animation_outlined, title: '动效', subtitle: '转场与减少动态效果'),
    (icon: Icons.accessibility_new_rounded, title: '无障碍', subtitle: '对比度与辅助标签'),
    (icon: Icons.info_outline_rounded, title: '关于模板', subtitle: '结构与使用说明'),
  ];

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 920;
    return desktop ? _buildDesktop(context) : _buildCompact(context);
  }

  Widget _buildDesktop(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          SizedBox(
            key: const ValueKey('settings-wide-master'),
            width: 360,
            child: Column(
              children: [
                const _SettingsPaneHeader(
                  key: ValueKey('settings-master-header'),
                  title: '设置',
                ),
                const Divider(height: 1),
                Expanded(
                  child: _SettingsMaster(
                    selected: _section,
                    onSelected: (value) => setState(() => _section = value),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            key: const ValueKey('settings-wide-detail'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: Column(
                  children: [
                    _SettingsPaneHeader(
                      key: ValueKey('settings-detail-header-$_section'),
                      title: _sections[_section].title,
                    ),
                    const Divider(height: 1),
                    Expanded(child: _detail(_section)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Column(
      children: [
        const AppPageHeader(title: '设置', subtitle: '个性化模板体验'),
        Expanded(
          child: _SettingsMaster(
            selected: -1,
            onSelected: (value) => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: SafeArea(
                    child: _MobileDetail(
                      title: _sections[value].title,
                      child: _detail(value),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detail(int index) {
    return switch (index) {
      0 => _SettingsDetail(
        children: [
          _SettingsGroup(
            title: '主题模式',
            children: [
              RadioGroup<ThemeMode>(
                groupValue: widget.themeMode,
                onChanged: (value) {
                  if (value != null) widget.onThemeModeChanged(value);
                },
                child: const Column(
                  children: [
                    RadioListTile(
                      value: ThemeMode.system,
                      title: Text('跟随系统'),
                      subtitle: Text('自动匹配设备的亮暗模式'),
                    ),
                    RadioListTile(value: ThemeMode.light, title: Text('亮色')),
                    RadioListTile(value: ThemeMode.dark, title: Text('暗色')),
                  ],
                ),
              ),
            ],
          ),
          const _SettingsGroup(
            title: '显示',
            children: [
              ListTile(
                title: Text('界面密度'),
                subtitle: Text('标准'),
                trailing: Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
      1 => _SettingsDetail(
        children: [
          _SettingsGroup(
            title: '动态效果',
            children: [
              SwitchListTile(
                value: _reduceMotionPreview,
                onChanged: (value) =>
                    setState(() => _reduceMotionPreview = value),
                title: const Text('减少动态效果'),
                subtitle: const Text('取消位移、缩放和交错延迟'),
              ),
            ],
          ),
          const _SettingsGroup(
            title: '转场时长',
            children: [
              ListTile(title: Text('独立页面'), trailing: Text('280 ms')),
              Divider(indent: 32, endIndent: 32),
              ListTile(title: Text('同路由内容'), trailing: Text('220 ms')),
            ],
          ),
        ],
      ),
      2 => _SettingsDetail(
        children: [
          _SettingsGroup(
            title: '视觉',
            children: [
              SwitchListTile(
                value: _highContrastPreview,
                onChanged: (value) =>
                    setState(() => _highContrastPreview = value),
                title: const Text('高对比度预览'),
                subtitle: const Text('检查正文与状态对比度'),
              ),
            ],
          ),
          const _SettingsGroup(
            title: '语义',
            children: [
              ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('图标按钮均包含辅助标签'),
                trailing: Text('通过'),
              ),
            ],
          ),
        ],
      ),
      _ => const _SettingsDetail(
        children: [
          _SettingsGroup(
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
    };
  }
}

class _SettingsPaneHeader extends StatelessWidget {
  const _SettingsPaneHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _SettingsMaster extends StatelessWidget {
  const _SettingsMaster({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _SettingsPageState._sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final section = _SettingsPageState._sections[index];
          return ListTile(
            minTileHeight: 56,
            selected: selected == index,
            selectedTileColor: Theme.of(context).colorScheme.secondaryContainer,
            selectedColor: Theme.of(context).colorScheme.onSecondaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            leading: Icon(section.icon),
            title: Text(section.title),
            subtitle: Text(section.subtitle),
            trailing: selected < 0
                ? const Icon(Icons.chevron_right_rounded)
                : null,
            onTap: () => onSelected(index),
          );
        },
      ),
    );
  }
}

class _SettingsDetail extends StatelessWidget {
  const _SettingsDetail({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 48),
      children: children,
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _MobileDetail extends StatelessWidget {
  const _MobileDetail({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 64,
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

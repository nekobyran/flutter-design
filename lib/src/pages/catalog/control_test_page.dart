import 'package:flutter/material.dart';

import '../../shared/widgets/adaptive_action_menu.dart';
import '../../shared/widgets/adaptive_master_detail_layout.dart';
import '../../shared/widgets/adaptive_multi_select_action_bar.dart';
import '../../shared/widgets/adaptive_navigation_bar.dart';
import '../../shared/widgets/app_category_bar.dart';
import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_sidebar_layout.dart';
import 'control_catalog.dart';

class ControlTestPage extends StatefulWidget {
  const ControlTestPage({super.key, required this.definition});

  final ControlDefinition definition;

  @override
  State<ControlTestPage> createState() => _ControlTestPageState();
}

class _ControlTestPageState extends State<ControlTestPage> {
  bool _toggle = true;
  bool _checked = false;
  double _slider = .58;
  String _choice = '标准';
  final Set<String> _filters = {'可交互'};
  String _segment = '预览';
  String _radioChoice = 'A';
  int _index = 0;
  int _category = 0;
  bool _sidebarExpanded = false;
  int _selectedCount = 2;
  bool _alternateContent = false;

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final definition = widget.definition;
    return Scaffold(
      appBar: AppBar(
        title: Text(definition.title),
        actions: [
          if (definition.owned)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: _OwnedTestBadge()),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: _DemoPanel(child: _buildDemo(context, definition.kind)),
          ),
        ),
      ),
    );
  }

  Widget _buildDemo(BuildContext context, ControlDemoKind kind) {
    return switch (kind) {
      ControlDemoKind.filledButton => Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton(
            onPressed: () => _notify('FilledButton'),
            child: const Text('主要操作'),
          ),
          FilledButton.tonal(
            onPressed: () => _notify('FilledButton.tonal'),
            child: const Text('次要操作'),
          ),
        ],
      ),
      ControlDemoKind.outlinedButton => OutlinedButton.icon(
        onPressed: () => _notify('OutlinedButton'),
        icon: const Icon(Icons.open_in_new_rounded),
        label: const Text('普通操作'),
      ),
      ControlDemoKind.iconButton => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _notify('IconButton'),
            tooltip: '收藏',
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          IconButton.filledTonal(
            onPressed: () => _notify('IconButton.filledTonal'),
            tooltip: '固定',
            icon: const Icon(Icons.push_pin_outlined),
          ),
        ],
      ),
      ControlDemoKind.switchControl => SwitchListTile(
        title: const Text('启用即时预览'),
        value: _toggle,
        onChanged: (value) => setState(() => _toggle = value),
      ),
      ControlDemoKind.slider => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('当前值 ${(_slider * 100).round()}%'),
          Slider(
            value: _slider,
            label: '${(_slider * 100).round()}%',
            onChanged: (value) => setState(() => _slider = value),
          ),
        ],
      ),
      ControlDemoKind.choiceChip => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final label in const ['紧凑', '标准', '舒展'])
            ChoiceChip(
              label: Text(label),
              selected: _choice == label,
              onSelected: (_) => setState(() => _choice = label),
            ),
        ],
      ),
      ControlDemoKind.filterChip => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final label in const ['可交互', '含动效', '无障碍'])
            FilterChip(
              label: Text(label),
              selected: _filters.contains(label),
              onSelected: (selected) => setState(() {
                selected ? _filters.add(label) : _filters.remove(label);
              }),
            ),
        ],
      ),
      ControlDemoKind.textField => const TextField(
        decoration: InputDecoration(
          labelText: '项目名称',
          hintText: '输入内容进行测试',
          prefixIcon: Icon(Icons.drive_file_rename_outline),
        ),
      ),
      ControlDemoKind.segmentedButton => SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: '预览', label: Text('预览')),
          ButtonSegment(value: '源码', label: Text('源码')),
          ButtonSegment(value: '日志', label: Text('日志')),
        ],
        selected: {_segment},
        onSelectionChanged: (value) => setState(() => _segment = value.first),
      ),
      ControlDemoKind.checkbox => CheckboxListTile(
        title: const Text('启用辅助功能'),
        value: _checked,
        onChanged: (value) => setState(() => _checked = value ?? false),
      ),
      ControlDemoKind.radio => RadioGroup<String>(
        groupValue: _radioChoice,
        onChanged: (value) {
          if (value != null) setState(() => _radioChoice = value);
        },
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(value: 'A', title: Text('方案 A')),
            RadioListTile(value: 'B', title: Text('方案 B')),
          ],
        ),
      ),
      ControlDemoKind.floatingActionButton => SizedBox(
        height: 160,
        child: Align(
          alignment: Alignment.bottomRight,
          child: FloatingActionButton.extended(
            onPressed: () => _notify('FloatingActionButton'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('添加'),
          ),
        ),
      ),
      ControlDemoKind.navigationBar => NavigationBar(
        selectedIndex: _index.clamp(0, 2).toInt(),
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: '首页'),
          NavigationDestination(
            icon: Icon(Icons.widgets_outlined),
            label: '控件',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: '设置',
          ),
        ],
      ),
      ControlDemoKind.navigationRail => SizedBox(
        height: 320,
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _index.clamp(0, 2).toInt(),
              onDestinationSelected: (value) => setState(() => _index = value),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  label: Text('首页'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.widgets_outlined),
                  label: Text('控件'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  label: Text('设置'),
                ),
              ],
            ),
            const Expanded(child: Center(child: Text('NavigationRail 内容区'))),
          ],
        ),
      ),
      ControlDemoKind.alertDialog => FilledButton.icon(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认操作'),
            content: const Text('这是标准 Material AlertDialog 测试。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('确认'),
              ),
            ],
          ),
        ),
        icon: const Icon(Icons.open_in_new_rounded),
        label: const Text('打开 AlertDialog'),
      ),
      ControlDemoKind.adaptiveActionMenu => AppAdaptiveActionMenu(
        semanticLabel: '动作菜单测试',
        entries: [
          AppActionMenuItem(
            label: '打开',
            icon: Icons.folder_open_rounded,
            onPressed: () => _notify('打开'),
          ),
          AppActionSubmenu(
            label: '导出为',
            icon: Icons.ios_share_rounded,
            entries: [
              AppActionMenuItem(
                label: 'PNG',
                icon: Icons.image_outlined,
                onPressed: () => _notify('导出 PNG'),
              ),
              AppActionMenuItem(
                label: 'JSON',
                icon: Icons.data_object_rounded,
                onPressed: () => _notify('导出 JSON'),
              ),
            ],
          ),
          AppActionMenuItem(
            label: '删除',
            icon: Icons.delete_outline_rounded,
            destructive: true,
            onPressed: () => _notify('删除'),
          ),
        ],
        builder: (context, showMenu) => FilledButton.tonalIcon(
          onPressed: showMenu,
          icon: const Icon(Icons.more_horiz_rounded),
          label: const Text('打开自有菜单'),
        ),
      ),
      ControlDemoKind.materialDialog => FilledButton.icon(
        onPressed: () async {
          final value = await showAppMaterialNameDialog(context);
          if (mounted && value != null) _notify('输入：$value');
        },
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('打开自有弹窗'),
      ),
      ControlDemoKind.categoryBar => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppCategoryBar(
            labels: const ['控件', '布局', '动效', '平台'],
            selectedIndex: _category,
            onSelected: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: 24),
          Text('当前分类：${['控件', '布局', '动效', '平台'][_category]}'),
        ],
      ),
      ControlDemoKind.adaptiveNavigation => SizedBox(
        height: 420,
        child: AppAdaptiveNavigationBar(
          destinations: const [
            AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
            AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
            AppDestination(
              '设置',
              Icons.settings_outlined,
              Icons.settings_rounded,
            ),
          ],
          selectedIndex: _index.clamp(0, 2).toInt(),
          onDestinationSelected: (value) => setState(() => _index = value),
          child: Center(
            child: Text(
              '当前目的地：${['首页', '控件', '设置'][_index.clamp(0, 2).toInt()]}',
            ),
          ),
        ),
      ),
      ControlDemoKind.sidebarLayout => SizedBox(
        height: 420,
        child: AppSidebarLayout(
          expanded: _sidebarExpanded,
          header: Row(
            children: [
              IconButton(
                onPressed: () =>
                    setState(() => _sidebarExpanded = !_sidebarExpanded),
                tooltip: _sidebarExpanded ? '收起侧边栏' : '展开侧边栏',
                icon: Icon(
                  _sidebarExpanded
                      ? Icons.menu_open_rounded
                      : Icons.menu_rounded,
                ),
              ),
              const SizedBox(width: 8),
              const Text('侧边栏测试'),
            ],
          ),
          sidebar: ListView(
            padding: const EdgeInsets.all(12),
            children: const [
              ListTile(leading: Icon(Icons.inbox_outlined), title: Text('收件箱')),
              ListTile(leading: Icon(Icons.folder_outlined), title: Text('项目')),
              ListTile(leading: Icon(Icons.history_rounded), title: Text('历史')),
            ],
          ),
          child: const Center(child: Text('观察侧边栏与内容层的同步运动')),
        ),
      ),
      ControlDemoKind.adaptiveMasterDetail => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 920,
          height: 420,
          child: AppAdaptiveMasterDetailLayout(
            master: ListView(
              children: const [
                ListTile(selected: true, title: Text('颜色系统')),
                ListTile(title: Text('导航结构')),
                ListTile(title: Text('动效曲线')),
              ],
            ),
            detail: const Center(child: Text('主从布局详情区域')),
          ),
        ),
      ),
      ControlDemoKind.adaptiveMultiSelectActionBar => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              OutlinedButton(
                onPressed: () => setState(
                  () =>
                      _selectedCount = (_selectedCount - 1).clamp(0, 6).toInt(),
                ),
                child: const Text('-1'),
              ),
              const SizedBox(width: 12),
              Text('已选 $_selectedCount / 6'),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => setState(
                  () =>
                      _selectedCount = (_selectedCount + 1).clamp(0, 6).toInt(),
                ),
                child: const Text('+1'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppAdaptiveMultiSelectActionBar(
            selectedCount: _selectedCount,
            totalCount: 6,
            onToggleSelectAll: () =>
                setState(() => _selectedCount = _selectedCount == 6 ? 0 : 6),
            actions: [
              AppMultiSelectAction(
                label: '复制',
                icon: Icons.copy_rounded,
                onPressed: () => _notify('复制'),
              ),
              AppMultiSelectAction(
                label: '移动',
                icon: Icons.drive_file_move_outline,
                onPressed: () => _notify('移动'),
              ),
              AppMultiSelectAction(
                label: '删除',
                icon: Icons.delete_outline_rounded,
                destructive: true,
                onPressed: () => _notify('删除'),
              ),
            ],
          ),
        ],
      ),
      ControlDemoKind.pinnedMultiSelectLayout => SizedBox(
        height: 340,
        child: AppPinnedMultiSelectLayout(
          selectedCount: _selectedCount,
          totalCount: 6,
          onToggleSelectAll: () =>
              setState(() => _selectedCount = _selectedCount == 6 ? 0 : 6),
          actions: [
            AppMultiSelectAction(
              label: '复制',
              icon: Icons.copy_rounded,
              onPressed: () => _notify('复制'),
            ),
            AppMultiSelectAction(
              label: '删除',
              icon: Icons.delete_outline_rounded,
              destructive: true,
              onPressed: () => _notify('删除'),
            ),
          ],
          child: Center(
            child: FilledButton.tonal(
              onPressed: () =>
                  setState(() => _selectedCount = _selectedCount == 0 ? 2 : 0),
              child: Text(_selectedCount == 0 ? '选择 2 项' : '清空选择'),
            ),
          ),
        ),
      ),
      ControlDemoKind.contentPageSwitcher => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('页面 A')),
              ButtonSegment(value: true, label: Text('页面 B')),
            ],
            selected: {_alternateContent},
            onSelectionChanged: (value) =>
                setState(() => _alternateContent = value.first),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 160,
            child: AppContentPageSwitcher(
              child: Center(
                key: ValueKey(_alternateContent),
                child: Text(_alternateContent ? '页面 B' : '页面 A'),
              ),
            ),
          ),
        ],
      ),
      ControlDemoKind.pageHeader => const AppPageHeader(
        title: '页面标题',
        subtitle: '副标题直接说明当前页面用途',
        actions: [
          IconButton(
            onPressed: null,
            tooltip: '示例操作',
            icon: Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
    };
  }
}

class _DemoPanel extends StatelessWidget {
  const _DemoPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );
  }
}

class _OwnedTestBadge extends StatelessWidget {
  const _OwnedTestBadge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.tertiary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '自有',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: colors.onTertiary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

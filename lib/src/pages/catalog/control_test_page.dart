import 'dart:io';

import 'package:flutter/material.dart';

import '../../shared/platform/app_file_picker_platform.dart';
import '../../shared/widgets/adaptive_action_menu.dart';
import '../../shared/widgets/adaptive_master_detail_layout.dart';
import '../../shared/widgets/adaptive_multi_select_action_bar.dart';
import '../../shared/widgets/adaptive_navigation_bar.dart';
import '../../shared/widgets/app_category_bar.dart';
import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_file_picker.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_open_with.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_sidebar_master_detail_layout.dart';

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
  int _standardPreviewIndex = 0;
  int? _standardExplicitIndex;
  int _sidebarContextIndex = 0;
  bool _compactSidebarOpen = false;
  int _selectedCount = 2;
  bool _alternateContent = false;
  AppFileEntry? _selectedFile;
  late final Future<String> _openWithDemoPath;

  @override
  void initState() {
    super.initState();
    _openWithDemoPath = _createOpenWithDemoFile();
  }

  Future<String> _createOpenWithDemoFile() async {
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}flutter_design_open_with_demo.txt',
    );
    await file.writeAsString('Flutter Design 自绘“更多方式打开”测试文件。\n');
    return file.path;
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final definition = widget.definition;
    if (definition.presentation == ControlDemoPresentation.fullPage) {
      return _buildFullPageDemo(context, definition);
    }

    return Scaffold(
      appBar: _buildTestAppBar(definition),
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

  AppBar _buildTestAppBar(ControlDefinition definition) {
    return AppBar(
      title: Text(definition.title),
      actions: [
        if (definition.owned)
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: _OwnedTestBadge()),
          ),
      ],
    );
  }

  Widget _buildFullPageDemo(
    BuildContext context,
    ControlDefinition definition,
  ) {
    final selectedIndex = _index.clamp(0, 2).toInt();
    final pageKey = ValueKey('full-page-demo-${definition.id}');

    switch (definition.kind) {
      case ControlDemoKind.floatingActionButton:
        return Scaffold(
          key: pageKey,
          appBar: _buildTestAppBar(definition),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '这是完整页面；FloatingActionButton 使用真实 Scaffold 槽位固定在右下角。',
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _notify('FloatingActionButton'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('添加'),
          ),
        );
      case ControlDemoKind.navigationBar:
        return Scaffold(
          key: pageKey,
          appBar: _buildTestAppBar(definition),
          body: Center(
            child: Text(
              '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (value) => setState(() => _index = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: '首页',
              ),
              NavigationDestination(
                icon: Icon(Icons.widgets_outlined),
                selectedIcon: Icon(Icons.widgets_rounded),
                label: '控件',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: '设置',
              ),
            ],
          ),
        );
      case ControlDemoKind.navigationRail:
        return Scaffold(
          key: pageKey,
          body: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (value) =>
                      setState(() => _index = value),
                  labelType: NavigationRailLabelType.all,
                  groupAlignment: 0,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: Text('首页'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.widgets_outlined),
                      selectedIcon: Icon(Icons.widgets_rounded),
                      label: Text('控件'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: Text('设置'),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      _FullPageInlineHeader(
                        definition: definition,
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case ControlDemoKind.adaptiveNavigation:
        return KeyedSubtree(
          key: pageKey,
          child: AppAdaptiveNavigationBar(
            destinations: const [
              AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
              AppDestination(
                '控件',
                Icons.widgets_outlined,
                Icons.widgets_rounded,
              ),
              AppDestination(
                '设置',
                Icons.settings_outlined,
                Icons.settings_rounded,
              ),
            ],
            selectedIndex: selectedIndex,
            onDestinationSelected: (value) => setState(() => _index = value),
            child: SafeArea(
              child: Column(
                children: [
                  _FullPageInlineHeader(
                    definition: definition,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case ControlDemoKind.sidebarMasterDetail:
        return Scaffold(
          key: pageKey,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 840;
              return AppSidebarMasterDetailLayout(
                compactSidebarOpen: _compactSidebarOpen,
                onCompactSidebarChanged: (value) =>
                    setState(() => _compactSidebarOpen = value),
                sidebarKey: const ValueKey('sidebar-master-detail-pane'),
                detailKey: const ValueKey('sidebar-master-detail-detail-pane'),
                sidebar: _SidebarContextPane(
                  selectedIndex: _sidebarContextIndex,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: (index) => setState(() {
                    _sidebarContextIndex = index;
                    _compactSidebarOpen = false;
                  }),
                ),
                detail: _SidebarDetailPane(
                  selectedIndex: _sidebarContextIndex,
                  onOpenSidebar: wide
                      ? null
                      : () => setState(() => _compactSidebarOpen = true),
                ),
              );
            },
          ),
        );
      case ControlDemoKind.adaptiveMasterDetail:
        return Scaffold(
          key: pageKey,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >=
                  AppAdaptiveMasterDetailLayout.expandedBreakpoint;
              final visibleIndex =
                  _standardExplicitIndex ?? _standardPreviewIndex;
              if (!wide) {
                if (_standardExplicitIndex != null) {
                  return _StandardDetailPane(
                    selectedIndex: _standardExplicitIndex!,
                    onBack: () => setState(() => _standardExplicitIndex = null),
                  );
                }
                return _StandardMasterPane(
                  selectedIndex: _standardPreviewIndex,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: (index) => setState(() {
                    _standardPreviewIndex = index;
                    _standardExplicitIndex = index;
                  }),
                );
              }
              return AppAdaptiveMasterDetailLayout(
                outerPadding: EdgeInsets.zero,
                gap: 0,
                detailRadius: 0,
                masterColor: Theme.of(context).colorScheme.surfaceContainerLow,
                detailColor: Theme.of(context).colorScheme.surface,
                masterKey: const ValueKey('standard-master-detail-master-pane'),
                detailKey: const ValueKey('standard-master-detail-detail-pane'),
                master: _StandardMasterPane(
                  selectedIndex: visibleIndex,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: (index) => setState(() {
                    _standardPreviewIndex = index;
                    _standardExplicitIndex = index;
                  }),
                ),
                detail: _StandardDetailPane(selectedIndex: visibleIndex),
              );
            },
          ),
        );
      case ControlDemoKind.pinnedMultiSelectLayout:
        return Scaffold(
          key: pageKey,
          appBar: _buildTestAppBar(definition),
          body: AppPinnedMultiSelectLayout(
            selectedCount: _selectedCount,
            totalCount: 12,
            onToggleSelectAll: () =>
                setState(() => _selectedCount = _selectedCount == 12 ? 0 : 12),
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
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: 12,
              itemBuilder: (context, index) {
                final selected = index < _selectedCount;
                return CheckboxListTile(
                  value: selected,
                  onChanged: (_) => setState(() {
                    if (selected) {
                      _selectedCount = (_selectedCount - 1)
                          .clamp(0, 12)
                          .toInt();
                    } else {
                      _selectedCount = (_selectedCount + 1)
                          .clamp(0, 12)
                          .toInt();
                    }
                  }),
                  secondary: const Icon(Icons.insert_drive_file_outlined),
                  title: Text('示例文件 ${index + 1}'),
                  subtitle: const Text('完整页面列表内容'),
                );
              },
            ),
          ),
        );
      default:
        throw StateError(
          '${definition.kind} is not configured as a full-page control demo.',
        );
    }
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
      ControlDemoKind.filePicker => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('此控件完全由 Flutter 绘制目录浏览窗口，不调用系统文件选择器、SAF 或 file_selector。'),
          const SizedBox(height: 16),
          AppFilePickerButton(
            key: const ValueKey('app-file-picker-button'),
            value: _selectedFile,
            initialDirectory: Directory.systemTemp.path,
            filters: const [
              AppFileFilter(label: '所有文件'),
              AppFileFilter(label: '文档', extensions: ['txt', 'md', 'json']),
            ],
            onChanged: (file) => setState(() => _selectedFile = file),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            Text('已选择：${_selectedFile!.path}'),
            TextButton.icon(
              onPressed: () => setState(() => _selectedFile = null),
              icon: const Icon(Icons.close_rounded),
              label: const Text('清除选择'),
            ),
          ],
        ],
      ),
      ControlDemoKind.moreWaysToOpen => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('候选应用由平台枚举，但选择窗口完全由 Flutter 绘制；不会调用系统 Open With/Chooser。'),
          const SizedBox(height: 16),
          FutureBuilder<String>(
            future: _openWithDemoPath,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('创建测试文件失败：${snapshot.error}');
              }
              if (!snapshot.hasData) {
                return const CircularProgressIndicator();
              }
              return AppMoreWaysToOpenButton(
                path: snapshot.data!,
                onOpened: (handler) => _notify('已使用 ${handler.label} 打开'),
              );
            },
          ),
        ],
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
      ControlDemoKind.sidebarMasterDetail => const SizedBox.shrink(),
      ControlDemoKind.adaptiveMasterDetail => const SizedBox.shrink(),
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

class _StandardMasterPane extends StatelessWidget {
  const _StandardMasterPane({
    required this.selectedIndex,
    required this.onBack,
    required this.onSelected,
  });

  final int selectedIndex;
  final VoidCallback onBack;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = ['项目 1', '项目 2', '项目 3', '项目 4', '项目 5'];
    return SafeArea(
      child: Column(
        key: const ValueKey('standard-master-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '标准主从 · 主列表',
            subtitle: '紧凑屏为独立主页面；选择后进入从页面',
            onBack: onBack,
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => ListTile(
                selected: selectedIndex == index,
                leading: const Icon(Icons.folder_outlined),
                title: Text(items[index]),
                subtitle: Text('章节 ${index + 1}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onSelected(index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StandardDetailPane extends StatelessWidget {
  const _StandardDetailPane({required this.selectedIndex, this.onBack});

  final int selectedIndex;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          key: const ValueKey('standard-detail-pane-content'),
          children: [
            _MasterDetailPaneHeader(
              title: '标准主从 · 项目 ${selectedIndex + 1}',
              subtitle: '从页面可独立进入/返回；宽屏时与主列表并列',
              onBack: onBack,
              owned: true,
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                children: [
                  Text(
                    '两侧 pane 背景均从窗口顶部延伸，标题位于各自 pane 内部。',
                    key: const ValueKey('standard-master-detail-top-rule'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 20),
                  for (var index = 0; index < 8; index++)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text('内容章节 ${index + 1}'),
                      subtitle: const Text('标准主从可承载子列表，也可承载列表项目的详细内容。'),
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

class _SidebarContextPane extends StatelessWidget {
  const _SidebarContextPane({
    required this.selectedIndex,
    required this.onBack,
    required this.onSelected,
  });

  final int selectedIndex;
  final VoidCallback onBack;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        key: const ValueKey('sidebar-context-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '侧边栏主从 · 列表',
            subtitle: '持续存在的目录 / 分类 / 工作区上下文',
            onBack: onBack,
            owned: true,
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: 8,
              itemBuilder: (context, index) => ListTile(
                selected: selectedIndex == index,
                leading: Icon(
                  index.isEven
                      ? Icons.workspaces_outline
                      : Icons.settings_outlined,
                ),
                title: Text('工作区 ${index + 1}'),
                subtitle: const Text('右侧保持同一个详细内容页面'),
                onTap: () => onSelected(index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarDetailPane extends StatelessWidget {
  const _SidebarDetailPane({required this.selectedIndex, this.onOpenSidebar});

  final int selectedIndex;
  final VoidCallback? onOpenSidebar;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        key: const ValueKey('sidebar-detail-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '详细内容 · 工作区 ${selectedIndex + 1}',
            subtitle: '左侧列表只切换上下文，右侧是持续的主要工作区',
            onMenu: onOpenSidebar,
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 36),
              children: [
                Text(
                  '第二种主从：左侧列表 + 右侧详细内容。背景从顶部开始，不放在公共标题下方。',
                  key: const ValueKey('sidebar-master-detail-top-rule'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                for (var index = 0; index < 7; index++) ...[
                  Text(
                    '详细分区 ${index + 1}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '这里模拟表单、说明、编辑器、预览等丰富详情内容；切换左侧项目不会把详情区当成第二个列表路由。',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterDetailPaneHeader extends StatelessWidget {
  const _MasterDetailPaneHeader({
    required this.title,
    required this.subtitle,
    this.onBack,
    this.onMenu,
    this.owned = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onMenu;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: '返回',
              icon: const Icon(Icons.arrow_back_rounded),
            )
          else if (onMenu != null)
            IconButton(
              key: const ValueKey('sidebar-master-detail-menu'),
              onPressed: onMenu,
              tooltip: '打开列表',
              icon: const Icon(Icons.menu_rounded),
            )
          else
            const SizedBox(width: 48),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (owned) ...[const SizedBox(width: 8), const _OwnedTestBadge()],
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _FullPageInlineHeader extends StatelessWidget {
  const _FullPageInlineHeader({required this.definition, required this.onBack});

  final ControlDefinition definition;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  definition.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (definition.owned) const _OwnedTestBadge(),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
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

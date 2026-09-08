import 'package:flutter/material.dart';

import '../../shared/widgets/app_category_bar.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_sidebar_layout.dart';
import '../../shared/widgets/showcase_section.dart';
import 'showcase_list.dart';

class NavigationShowcase extends StatefulWidget {
  const NavigationShowcase({super.key});

  @override
  State<NavigationShowcase> createState() => _NavigationShowcaseState();
}

class _NavigationShowcaseState extends State<NavigationShowcase> {
  int _category = 0;
  int _page = 0;
  String _filter = '全部';
  final Set<String> _multiFilters = {'可交互'};

  @override
  Widget build(BuildContext context) {
    return ShowcaseList(
      children: [
        const ShowcaseSection(
          title: '自适应主导航',
          description:
              '当前应用就是实时样板：宽屏使用 NavigationRail，紧凑宽度切换 NavigationBar，目的地模型不变。',
          child: _NavigationPreview(),
        ),
        const ShowcaseSection(
          title: '侧边栏控件',
          description:
              '按参考视频标定：左侧栏约占视口 28%，open 约 192ms、close 约 160ms；页面向右移动完整 sidebar 宽度，sidebar 仅移动 0.5W 形成 reveal/parallax；表面使用自绘背景与右侧边缘线。',
          child: _SidebarPreview(),
        ),
        ShowcaseSection(
          title: '一级分类栏',
          description: '固定于标题下方；下划线严格跟随文本宽度，字号与字重不跳变。',
          child: DemoSurface(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                AppCategoryBar(
                  labels: const ['组件', '布局', '动效', '平台'],
                  selectedIndex: _category,
                  onSelected: (value) => setState(() => _category = value),
                ),
                SizedBox(
                  height: 72,
                  child: Center(
                    child: Text('当前分类：${['组件', '布局', '动效', '平台'][_category]}'),
                  ),
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '筛选标签栏',
          description: '单选使用 ChoiceChip，多选使用 FilterChip；内容宽度自适应且不换行。',
          child: DemoSurface(
            child: SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final label in ['全部', '桌面', '移动', 'Material 3']) ...[
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == label,
                      onSelected: (_) => setState(() => _filter = label),
                    ),
                    const SizedBox(width: 8),
                  ],
                  for (final label in ['可交互', '含动效', '无障碍']) ...[
                    FilterChip(
                      label: Text(label),
                      selected: _multiFilters.contains(label),
                      onSelected: (selected) => setState(() {
                        selected
                            ? _multiFilters.add(label)
                            : _multiFilters.remove(label);
                      }),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
        ),
        ShowcaseSection(
          title: '页面标签栏',
          description: '120–240dp 标签、40dp 高、选中标签与下方工作区使用连续 surface。',
          child: _PageTabsDemo(
            selectedIndex: _page,
            onSelected: (value) => setState(() => _page = value),
          ),
        ),
        ShowcaseSection(
          title: '第三级进入选择弹窗',
          description: '超过两级不继续堆叠栏，改用官方 Material 选择弹窗并显示当前路径。',
          child: DemoSurface(
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _showDepthDialog(context),
                icon: const Icon(Icons.account_tree_outlined),
                label: const Text('组件 / 输入 / 选择控件…'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showDepthDialog(BuildContext context) async {
    var choice = 'Radio';
    await showAppMaterialDialog<void>(
      context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('组件 / 输入 / 选择控件'),
          content: RadioGroup<String>(
            groupValue: choice,
            onChanged: (value) {
              if (value != null) setDialogState(() => choice = value);
            },
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile(value: 'Radio', title: Text('Radio 单选')),
                RadioListTile(value: 'Checkbox', title: Text('Checkbox 多选')),
                RadioListTile(value: 'Switch', title: Text('Switch 开关')),
              ],
            ),
          ),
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
    );
  }
}

class _NavigationPreview extends StatelessWidget {
  const _NavigationPreview();

  @override
  Widget build(BuildContext context) {
    return DemoSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 620;
          if (narrow) {
            return NavigationBar(
              selectedIndex: 0,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  label: '概览',
                ),
                NavigationDestination(
                  icon: Icon(Icons.widgets_outlined),
                  label: '组件',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  label: '设置',
                ),
              ],
            );
          }
          return SizedBox(
            height: 220,
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: 0,
                  groupAlignment: 0,
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      label: Text('概览'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.widgets_outlined),
                      label: Text('组件'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.tune_outlined),
                      label: Text('设置'),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                const Expanded(child: Center(child: Text('共享目的地模型与回调'))),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SidebarPreview extends StatefulWidget {
  const _SidebarPreview();

  @override
  State<_SidebarPreview> createState() => _SidebarPreviewState();
}

class _SidebarPreviewState extends State<_SidebarPreview> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DemoSurface(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 360,
        child: AppSidebarLayout(
          expanded: _expanded,
          header: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('sidebar-preview-back'),
                  onPressed: () {},
                  tooltip: '返回',
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                const Text(
                  '资料库',
                  key: ValueKey('sidebar-preview-title'),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  key: const ValueKey('sidebar-preview-toggle'),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  tooltip: _expanded ? '收起侧边栏' : '展开侧边栏',
                  icon: Icon(
                    _expanded ? Icons.menu_open_rounded : Icons.menu_rounded,
                  ),
                ),
              ],
            ),
          ),
          sidebar: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              Text('项目', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              for (final item in const [
                ('Remote', Icons.computer_rounded),
                ('已安装', Icons.history_rounded),
                ('更多', Icons.more_horiz_rounded),
                ('nekostar', Icons.folder_outlined),
                ('gamelauncher', Icons.folder_outlined),
                ('Androidsimulator', Icons.folder_outlined),
              ])
                ListTile(
                  dense: true,
                  leading: Icon(item.$2, size: 20),
                  title: Text(item.$1),
                ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('聊天')),
                        ButtonSegment(value: 1, label: Text('来源')),
                      ],
                      selected: const {0},
                      onSelectionChanged: (_) {},
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Flutter 布局修复与发布',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '观察 sidebar 与页面内容同时向右运动；顶部标题与返回按钮在整个动画期间保持原坐标。',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageTabsDemo extends StatelessWidget {
  const _PageTabsDemo({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const labels = ['设计稿', '令牌表', '交互说明'];
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 12, top: 8),
              itemCount: labels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final selected = index == selectedIndex;
                return Material(
                  color: selected ? colors.surface : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: InkWell(
                    onTap: () => onSelected(index),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: SizedBox(
                      width: 160,
                      height: 40,
                      child: Row(
                        children: [
                          const SizedBox(width: 16),
                          const Icon(Icons.description_outlined, size: 18),
                          const SizedBox(width: 12),
                          Expanded(child: Text(labels[index], maxLines: 1)),
                          IconButton(
                            onPressed: () {},
                            tooltip: '关闭${labels[index]}',
                            iconSize: 18,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            height: 100,
            width: double.infinity,
            color: colors.surface,
            alignment: Alignment.center,
            child: Text('${labels[selectedIndex]}工作区'),
          ),
        ],
      ),
    );
  }
}

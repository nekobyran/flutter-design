import 'package:flutter/material.dart';

import '../../shared/widgets/adaptive_multi_select_action_bar.dart';
import '../../shared/widgets/showcase_section.dart';
import 'showcase_list.dart';

class SelectionShowcase extends StatefulWidget {
  const SelectionShowcase({super.key});

  @override
  State<SelectionShowcase> createState() => _SelectionShowcaseState();
}

class _SelectionShowcaseState extends State<SelectionShowcase> {
  static const _items = [
    ('设计令牌.json', '12 KB'),
    ('导航样板.dart', '8 KB'),
    ('弹窗规范.md', '24 KB'),
    ('动效曲线.dart', '6 KB'),
    ('主题预览.png', '2.4 MB'),
    ('平台边界.md', '18 KB'),
  ];

  final Set<int> _selected = {0, 2};

  List<AppMultiSelectAction> get _actions => [
    AppMultiSelectAction(
      label: '复制',
      icon: Icons.copy_rounded,
      onPressed: () => _notify('已复制 ${_selected.length} 项'),
    ),
    AppMultiSelectAction(
      label: '移动',
      icon: Icons.drive_file_move_outline,
      onPressed: () => _notify('移动 ${_selected.length} 项'),
    ),
    AppMultiSelectAction(
      label: '分享',
      icon: Icons.share_outlined,
      onPressed: () => _notify('分享 ${_selected.length} 项'),
    ),
    AppMultiSelectAction(
      label: '归档',
      icon: Icons.archive_outlined,
      onPressed: () => _notify('归档 ${_selected.length} 项'),
    ),
    AppMultiSelectAction(
      label: '删除',
      icon: Icons.delete_outline_rounded,
      destructive: true,
      onPressed: () => _notify('删除 ${_selected.length} 项'),
    ),
  ];

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggleAll() {
    setState(() {
      if (_selected.length == _items.length) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(List.generate(_items.length, (index) => index));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '可操作选择列表',
          description: '点击项目切换选择；状态只改变颜色与勾选，不改变行高和布局。',
          child: DemoSurface(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (var index = 0; index < _items.length; index++)
                  ListTile(
                    key: ValueKey('selectable-item-$index'),
                    selected: _selected.contains(index),
                    selectedTileColor: Theme.of(
                      context,
                    ).colorScheme.secondaryContainer,
                    leading: Checkbox(
                      value: _selected.contains(index),
                      onChanged: (_) => _toggle(index),
                    ),
                    title: Text(_items[index].$1),
                    subtitle: Text(_items[index].$2),
                    onTap: () => _toggle(index),
                  ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '当前平台批量操作',
          description: '桌面按规范使用菜单承载；移动端使用贴底、全宽、无圆角的 64dp Material 栏。',
          child: DemoSurface(
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppAdaptiveMultiSelectActionBar(
                key: const ValueKey('adaptive-multi-select-actions'),
                selectedCount: _selected.length,
                totalCount: _items.length,
                onToggleSelectAll: _toggleAll,
                actions: _actions,
              ),
            ),
          ),
        ),
        ShowcaseSection(
          title: '移动端多选栏预览',
          description: '动作区独立横向滚动；存在隐藏动作时显示前进按钮，每次移动 72% 可视宽度。',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AppAdaptiveMultiSelectActionBar(
              key: const ValueKey('mobile-multi-select-preview'),
              platform: TargetPlatform.android,
              selectedCount: _selected.length,
              totalCount: _items.length,
              onToggleSelectAll: _toggleAll,
              actions: _actions,
            ),
          ),
        ),
        const ShowcaseSection(
          title: '与 MaterialFiles 一致的动作优先级',
          child: DemoSurface(
            child: ListTile(
              leading: Icon(Icons.touch_app_outlined),
              title: Text('高频动作直接可见，其余动作进入菜单'),
              subtitle: Text('复制、移动、删除保持快速访问；归档与分享仍由同一动作模型驱动。'),
            ),
          ),
        ),
      ],
    );
  }

  void _toggle(int index) {
    setState(() {
      if (!_selected.add(index)) _selected.remove(index);
    });
  }
}

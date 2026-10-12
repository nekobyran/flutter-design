import 'package:flutter/material.dart';

import 'package:flutter_design/src/shared/widgets/adaptive_multi_select_action_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_toast.dart';
import 'showcase_section.dart';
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

  final Set<int> _selected = {};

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
    AppToastScope.maybeOf(context)?.show(message: message);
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
    final embedded = ShowcaseScrollScope.isEmbedded(context);
    final content = ShowcaseList(
      children: [
        ShowcaseSection(
          title: '可操作选择列表',
          description: '初始不预选；勾选任意项目后，批量操作使用同一真实选择状态。',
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
                      key: ValueKey('selectable-checkbox-$index'),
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
          title: '固定底部批量操作',
          description: embedded
              ? '单页规范中使用一个有界预览区展示真实固定栏；整个规范页面本身仍只有一个纵向滚动容器。'
              : '功能栏独立于滚动列表，滚动时位置不变，选择清空后自动隐藏。',
          child: embedded
              ? DemoSurface(
                  padding: EdgeInsets.zero,
                  child: SizedBox(
                    height: 180,
                    child: AppPinnedMultiSelectLayout(
                      key: const ValueKey('pinned-multi-select-layout'),
                      selectedCount: _selected.length,
                      totalCount: _items.length,
                      onToggleSelectAll: _toggleAll,
                      actions: _actions,
                      actionBarKey: const ValueKey(
                        'adaptive-multi-select-actions',
                      ),
                      pinnedBarKey: const ValueKey('pinned-multi-select-bar'),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _selected.isEmpty
                                ? '先在上方选择项目；操作栏会固定在此预览区底部。'
                                : '已选择 ${_selected.length} 项；操作栏固定在预览区底部。',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : const DemoSurface(
                  child: ListTile(
                    leading: Icon(Icons.vertical_align_bottom_rounded),
                    title: Text('同一真实选择状态驱动跨平台呈现'),
                    subtitle: Text('桌面端底部固定菜单；移动端为全宽、无圆角的 64dp Material 栏。'),
                  ),
                ),
        ),
        const ShowcaseSection(
          title: '动作区与可访问性',
          description: '移动端动作区独立横向滚动；存在隐藏动作时最右显示前进按钮，每次移动 72% 可视宽度。',
          child: DemoSurface(
            child: ListTile(
              leading: Icon(Icons.touch_app_outlined),
              title: Text('高频动作与其余动作共用模型'),
              subtitle: Text('单击执行，长按显示文本；桌面菜单保留键盘、鼠标与语义操作。'),
            ),
          ),
        ),
      ],
    );

    if (embedded) return content;
    return AppPinnedMultiSelectLayout(
      key: const ValueKey('pinned-multi-select-layout'),
      selectedCount: _selected.length,
      totalCount: _items.length,
      onToggleSelectAll: _toggleAll,
      actions: _actions,
      actionBarKey: const ValueKey('adaptive-multi-select-actions'),
      pinnedBarKey: const ValueKey('pinned-multi-select-bar'),
      child: content,
    );
  }

  void _toggle(int index) {
    setState(() {
      if (!_selected.add(index)) _selected.remove(index);
    });
  }
}

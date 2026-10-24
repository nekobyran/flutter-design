import 'package:flutter/material.dart';

import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';
import 'package:flutter_design/src/shared/widgets/app_custom_painted_control.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';
import 'package:flutter_design/src/shared/widgets/app_slider.dart';
import 'package:flutter_design/src/shared/widgets/app_toast.dart';
import 'showcase_section.dart';
import 'showcase_list.dart';

enum InteractionShowcaseMode { controls, menus }

class InteractionShowcase extends StatefulWidget {
  const InteractionShowcase({super.key, required this.mode});

  final InteractionShowcaseMode mode;

  @override
  State<InteractionShowcase> createState() => _InteractionShowcaseState();
}

class _InteractionShowcaseState extends State<InteractionShowcase> {
  bool _switchValue = true;
  double _sliderValue = .62;
  String _choice = '标准';

  void _notify(String message) {
    AppToastScope.maybeOf(context)?.show(message: message);
  }

  @override
  Widget build(BuildContext context) {
    return widget.mode == InteractionShowcaseMode.controls
        ? _buildControls()
        : _buildMenus();
  }

  Widget _buildControls() {
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: 'Material 3 按钮层级',
          description: '使用官方 Filled、Tonal、Outlined、Text 与 IconButton，不自绘等价控件。',
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: () => _notify('主要操作已执行'),
                child: const Text('主要操作'),
              ),
              FilledButton.tonal(
                onPressed: () => _notify('次要操作已执行'),
                child: const Text('次要操作'),
              ),
              OutlinedButton(
                onPressed: () => _notify('普通操作已执行'),
                child: const Text('普通操作'),
              ),
              TextButton(
                onPressed: () => _notify('轻量操作已执行'),
                child: const Text('轻量操作'),
              ),
              IconButton.filledTonal(
                onPressed: () => _notify('已收藏'),
                tooltip: '收藏',
                icon: const Icon(Icons.favorite_border_rounded),
              ),
            ],
          ),
        ),
        ShowcaseSection(
          title: '选择、范围与输入',
          child: DemoSurface(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('启用即时预览'),
                  subtitle: const Text('状态变化不改变控件几何'),
                  value: _switchValue,
                  onChanged: (value) => setState(() => _switchValue = value),
                ),
                const Divider(),
                ListTile(
                  title: const Text('界面密度'),
                  trailing: Text('${(_sliderValue * 100).round()}%'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: AppSlider(
                    value: _sliderValue,
                    semanticLabel: '界面密度',
                    valueFormatter: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => setState(() => _sliderValue = value),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in ['紧凑', '标准', '舒展'])
                      ChoiceChip(
                        label: Text(label),
                        selected: _choice == label,
                        onSelected: (_) => setState(() => _choice = label),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const TextField(
                  decoration: InputDecoration(
                    labelText: '项目名称',
                    prefixIcon: Icon(Icons.drive_file_rename_outline),
                  ),
                ),
              ],
            ),
          ),
        ),
        const ShowcaseSection(
          title: '自绘控件',
          description:
              '仅在 Material 没有等价控件时使用 CustomPainter；必须保留语义、有限绘制范围和可测试几何。',
          child: DemoSurface(
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                AppCustomPaintedSignalControl(
                  progress: .72,
                  label: '同步进度',
                  valueLabel: '72%',
                ),
                AppCustomPaintedSignalControl(
                  progress: .38,
                  label: '资源占用',
                  valueLabel: '38%',
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '独立可点击卡片',
          description: '只有独立动作卡片可在桌面 hover/focus 时轻微抬升。',
          child: ResponsiveWrap(
            children: [
              _HoverActionCard(
                icon: Icons.rocket_launch_outlined,
                title: '创建原型',
                body: 'hover 时上移 4dp；退出严格反向。',
                onPressed: () => _notify('开始创建原型'),
              ),
              _HoverActionCard(
                icon: Icons.library_books_outlined,
                title: '浏览规范',
                body: '列表、菜单和设置项不会使用抬升效果。',
                onPressed: () => _notify('规范入口已打开'),
              ),
            ],
          ),
        ),
        ShowcaseSection(
          title: '页面级主操作',
          description: 'FAB 固定在安全边距内，使用 secondaryContainer 层级。',
          child: DemoSurface(
            child: SizedBox(
              height: 112,
              child: Align(
                alignment: Alignment.bottomRight,
                child: FloatingActionButton.extended(
                  onPressed: () => _notify('已添加展示项'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('添加展示项'),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenus() {
    final entries = <AppActionMenuEntry>[
      AppActionMenuItem(
        label: '新建项目',
        icon: Icons.add_rounded,
        shortcut: 'Ctrl+N',
        onPressed: () => _notify('新建项目'),
      ),
      AppActionMenuItem(
        itemKey: const ValueKey('menu-open'),
        label: '打开',
        icon: Icons.folder_open_rounded,
        shortcut: 'Ctrl+O',
        onPressed: () => _notify('打开'),
      ),
      AppActionMenuItem(
        label: '收藏',
        icon: Icons.star_border_rounded,
        shortcut: 'Ctrl+Shift+F',
        onPressed: () => _notify('收藏'),
      ),
      AppActionMenuItem(
        label: '重命名',
        icon: Icons.drive_file_rename_outline_rounded,
        shortcut: 'F2',
        onPressed: () => _notify('重命名'),
      ),
      const AppActionMenuDivider(),
      AppActionSubmenu(
        label: '移动到',
        icon: Icons.drive_file_move_outline,
        entries: [
          AppActionMenuItem(
            label: '收藏夹',
            icon: Icons.star_outline_rounded,
            onPressed: () => _notify('移动到收藏夹'),
          ),
          AppActionMenuItem(
            label: '项目资料',
            icon: Icons.folder_outlined,
            onPressed: () => _notify('移动到项目资料'),
          ),
          AppActionMenuItem(
            label: '归档',
            icon: Icons.archive_outlined,
            onPressed: () => _notify('移动到归档'),
          ),
        ],
      ),
      AppActionSubmenu(
        label: '导出为',
        icon: Icons.ios_share_rounded,
        entries: [
          AppActionMenuItem(
            label: 'PNG 图片',
            icon: Icons.image_outlined,
            onPressed: () => _notify('导出 PNG'),
          ),
          AppActionMenuItem(
            label: 'JSON 令牌',
            icon: Icons.data_object_rounded,
            onPressed: () => _notify('导出 JSON'),
          ),
        ],
      ),
      AppActionSubmenu(
        label: '分享',
        icon: Icons.share_outlined,
        entries: [
          AppActionMenuItem(
            label: '复制链接',
            icon: Icons.link_rounded,
            onPressed: () => _notify('复制分享链接'),
          ),
          AppActionMenuItem(
            label: '生成二维码',
            icon: Icons.qr_code_2_rounded,
            onPressed: () => _notify('生成分享二维码'),
          ),
        ],
      ),
      const AppActionMenuDivider(),
      AppActionMenuItem(
        label: '删除',
        icon: Icons.delete_outline_rounded,
        shortcut: 'Delete',
        destructive: true,
        onPressed: () => _notify('删除动作'),
      ),
    ];

    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '自适应动作菜单',
          description: '按钮单击打开；桌面右键、移动长按、Menu 与 Shift+F10 共享同一动作模型。',
          child: DemoSurface(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                AppAdaptiveActionMenu(
                  entries: entries,
                  semanticLabel: '示例动作菜单',
                  builder: (context, showMenu) => FilledButton.tonalIcon(
                    key: const ValueKey('action-menu-trigger'),
                    onPressed: showMenu,
                    icon: const Icon(Icons.more_horiz_rounded),
                    label: const Text('打开动作菜单'),
                  ),
                ),
                Builder(
                  builder: (context) {
                    final metrics = AppActionMenuMetrics.resolve(context);
                    final rootWidth = metrics.widthFor(context, entries);
                    return Text(
                      '当前 ${rootWidth.toStringAsFixed(0)}dp 一级菜单 · '
                      '四角同半径，子菜单与父菜单边缘贴合 · '
                      '${metrics.rowHeight.toStringAsFixed(0)}dp 行高；'
                      'surfaceContainerHigh + surfaceTint 层级色与原生 Material 渐隐',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '官方 Material 改进弹窗',
          description:
              '源码复刻质感文件的 Material 3 弹窗：0.80→1.00 中心放大淡入 400ms，退出仅淡出 150ms；输入校验不自动关闭。',
          child: DemoSurface(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  key: const ValueKey('material-dialog-trigger'),
                  onPressed: () async {
                    final result = await showAppMaterialNameDialog(context);
                    if (result != null && mounted) _notify('已创建“$result”');
                  },
                  icon: const Icon(Icons.create_new_folder_outlined),
                  label: const Text('新建项目'),
                ),
                OutlinedButton.icon(
                  onPressed: () => showAppMaterialDialog<void>(
                    context,
                    builder: (context) => AlertDialog(
                      icon: const Icon(Icons.delete_outline_rounded),
                      title: const Text('删除所选项目？'),
                      content: const Text('此操作只用于展示确认弹窗的 Material 语义。'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('取消'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('确认删除'),
                        ),
                      ],
                    ),
                  ),
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: const Text('确认弹窗'),
                ),
              ],
            ),
          ),
        ),
        const ShowcaseSection(
          title: '定位与分区',
          child: DemoSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: Icon(Icons.open_in_new_rounded),
                  title: Text('靠近触发点展开'),
                  subtitle: Text('接近屏幕边缘时自动翻转，并保留至少 8dp 安全边距。'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.horizontal_rule_rounded),
                  title: Text('分区使用单条 Divider'),
                  subtitle: Text('不使用空白行或字符伪造菜单分隔。'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HoverActionCard extends StatefulWidget {
  const _HoverActionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onPressed;

  @override
  State<_HoverActionCard> createState() => _HoverActionCardState();
}

class _HoverActionCardState extends State<_HoverActionCard> {
  bool _highlighted = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FocusableActionDetector(
      onShowFocusHighlight: (value) => setState(() => _highlighted = value),
      onShowHoverHighlight: (value) => setState(() => _highlighted = value),
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 300),
        curve: Curves.ease,
        transform: Matrix4.translationValues(0, _highlighted ? -4 : 0, 0),
        decoration: BoxDecoration(
          boxShadow: _highlighted
              ? [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.shadow.withValues(alpha: .16),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : const [],
        ),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onPressed,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    widget.icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(widget.body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/showcase_section.dart';
import 'showcase_list.dart';

class LayoutShowcase extends StatefulWidget {
  const LayoutShowcase({super.key});

  @override
  State<LayoutShowcase> createState() => _LayoutShowcaseState();
}

class _LayoutShowcaseState extends State<LayoutShowcase> {
  final ScrollController _scrollController = ScrollController();
  double _ratio = .30;
  int _selected = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '可调整主从布局',
          description: '默认 30:70；拖动、双击、方向键、Shift+方向键、Home/End 均可调整。宽度不足时回到单栏。',
          child: _ResizableMasterDetail(
            ratio: _ratio,
            selectedIndex: _selected,
            onRatioChanged: (value) => setState(() => _ratio = value),
            onSelected: (value) => setState(() => _selected = value),
          ),
        ),
        ShowcaseSection(
          title: '独立滚动与滚动条阈值',
          description: '内容超过三倍视口时桌面显示可交互 Scrollbar；跨阈值不预留空槽。',
          child: DemoSurface(
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 240,
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                interactive: true,
                child: ListView.separated(
                  controller: _scrollController,
                  itemCount: 24,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) => ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text('长内容项目 ${index + 1}'),
                    subtitle: const Text('滚动条只在确实需要时出现'),
                  ),
                ),
              ),
            ),
          ),
        ),
        const ShowcaseSection(
          title: '表面层级与标题所有权',
          child: DemoSurface(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.vertical_align_top_rounded),
                  title: Text('固定页面标题'),
                  subtitle: Text('标题在滚动视口外，始终使用页面 surface。'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.view_sidebar_outlined),
                  title: Text('主从两栏独立标题'),
                  subtitle: Text('左右标题同一高度约束、分别滚动；设置页是实时样板。'),
                ),
                Divider(),
                ListTile(
                  leading: Icon(Icons.layers_outlined),
                  title: Text('surfaceContainerLow → surfaceContainer'),
                  subtitle: Text('每层圆角与 16dp 内缩表达层级，不用卡片堆叠列表。'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResizableMasterDetail extends StatelessWidget {
  const _ResizableMasterDetail({
    required this.ratio,
    required this.selectedIndex,
    required this.onRatioChanged,
    required this.onSelected,
  });

  final double ratio;
  final int selectedIndex;
  final ValueChanged<double> onRatioChanged;
  final ValueChanged<int> onSelected;

  static const _labels = ['颜色系统', '导航结构', '动效曲线', '平台边界'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 840) {
          return DemoSurface(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (var index = 0; index < _labels.length; index++)
                  ListTile(
                    leading: const Icon(Icons.article_outlined),
                    title: Text(_labels[index]),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => onSelected(index),
                  ),
              ],
            ),
          );
        }

        const handleWidth = 24.0;
        final available = constraints.maxWidth - handleWidth;
        final minRatio = 320 / available;
        final maxRatio = (available - 480) / available;
        final resolvedRatio = ratio.clamp(minRatio, maxRatio);
        final masterWidth = available * resolvedRatio;
        return SizedBox(
          height: 420,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: Theme.of(context).colorScheme.surface,
                child: SizedBox(
                  width: masterWidth,
                  child: Column(
                    children: [
                      const _PaneHeader(title: '规范目录'),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _labels.length,
                          itemBuilder: (context, index) => ListTile(
                            selected: selectedIndex == index,
                            selectedTileColor: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            leading: const Icon(Icons.article_outlined),
                            title: Text(_labels[index]),
                            onTap: () => onSelected(index),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _SplitHandle(
                ratio: resolvedRatio,
                minRatio: minRatio,
                maxRatio: maxRatio,
                availableWidth: available,
                onChanged: onRatioChanged,
              ),
              Expanded(
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _PaneHeader(title: _labels[selectedIndex]),
                      const Divider(height: 1),
                      Expanded(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              '从栏内容保持自己的滚动、焦点和未保存输入。\n当前比例 ${(resolvedRatio * 100).round()}:${(100 - resolvedRatio * 100).round()}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SplitHandle extends StatefulWidget {
  const _SplitHandle({
    required this.ratio,
    required this.minRatio,
    required this.maxRatio,
    required this.availableWidth,
    required this.onChanged,
  });

  final double ratio;
  final double minRatio;
  final double maxRatio;
  final double availableWidth;
  final ValueChanged<double> onChanged;

  @override
  State<_SplitHandle> createState() => _SplitHandleState();
}

class _SplitHandleState extends State<_SplitHandle> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'split-handle');
  bool _active = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _move(double logicalPixels) {
    widget.onChanged(
      (widget.ratio + logicalPixels / widget.availableWidth).clamp(
        widget.minRatio,
        widget.maxRatio,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      slider: true,
      label: '调整主从栏比例',
      value: '${(widget.ratio * 100).round()}%',
      increasedValue:
          '${((widget.ratio + 8 / widget.availableWidth).clamp(widget.minRatio, widget.maxRatio) * 100).round()}%',
      decreasedValue:
          '${((widget.ratio - 8 / widget.availableWidth).clamp(widget.minRatio, widget.maxRatio) * 100).round()}%',
      onIncrease: () => _move(8),
      onDecrease: () => _move(-8),
      child: KeyboardListener(
        focusNode: _focusNode,
        onKeyEvent: (event) {
          if (event is! KeyDownEvent) return;
          final step = HardwareKeyboard.instance.isShiftPressed ? 32.0 : 8.0;
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) _move(-step);
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) _move(step);
          if (event.logicalKey == LogicalKeyboardKey.home) {
            widget.onChanged(widget.minRatio);
          }
          if (event.logicalKey == LogicalKeyboardKey.end) {
            widget.onChanged(widget.maxRatio);
          }
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          onEnter: (_) => setState(() => _active = true),
          onExit: (_) => setState(() => _active = _focusNode.hasFocus),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _focusNode.requestFocus,
            onDoubleTap: () => widget.onChanged(.30),
            onHorizontalDragStart: (_) => setState(() => _active = true),
            onHorizontalDragUpdate: (details) => _move(details.delta.dx),
            onHorizontalDragEnd: (_) => setState(() => _active = false),
            child: SizedBox(
              width: 24,
              child: Center(
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 120),
                  width: _active ? 12 : 4,
                  height: _active ? 64 : 60,
                  decoration: BoxDecoration(
                    color: _active
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(_active ? 6 : 2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaneHeader extends StatelessWidget {
  const _PaneHeader({required this.title});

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
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'fd_tab_controller.dart';
import 'fd_workspace_tab.dart';

typedef FdTabTearOffCallback = Future<void> Function(
  FdWorkspaceTab tab,
  Offset globalPosition,
);

class FdDraggableTabStrip extends StatefulWidget {
  const FdDraggableTabStrip({
    super.key,
    required this.controller,
    this.onTearOff,
    this.height = 40,
    this.tearOffMargin = 12,
  });

  final FdTabController controller;
  final FdTabTearOffCallback? onTearOff;
  final double height;
  final double tearOffMargin;

  @override
  State<FdDraggableTabStrip> createState() => _FdDraggableTabStripState();
}

class _FdDraggableTabStripState extends State<FdDraggableTabStrip> {
  final GlobalKey _stripKey = GlobalKey();
  Offset? _lastGlobalPosition;

  bool _isOutsideStrip(Offset globalPosition) {
    final box = _stripKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final local = box.globalToLocal(globalPosition);
    final expanded = Rect.fromLTWH(
      -widget.tearOffMargin,
      -widget.tearOffMargin,
      box.size.width + widget.tearOffMargin * 2,
      box.size.height + widget.tearOffMargin * 2,
    );
    return !expanded.contains(local);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final tabs = widget.controller.tabs;
        return SizedBox(
          key: _stripKey,
          height: widget.height,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: tabs.length,
            itemBuilder: (context, index) {
              final tab = tabs[index];
              final selected = widget.controller.selectedId == tab.id;
              return DragTarget<String>(
                onWillAcceptWithDetails: (details) => details.data != tab.id,
                onAcceptWithDetails: (details) {
                  widget.controller.reorder(details.data, index);
                },
                builder: (context, candidateData, rejectedData) {
                  final highlighted = candidateData.isNotEmpty;
                  final tabChild = _TabSurface(
                    tab: tab,
                    selected: selected,
                    highlighted: highlighted,
                    onSelected: () => widget.controller.select(tab.id),
                    onClose: tab.canClose
                        ? () => widget.controller.remove(tab.id)
                        : null,
                  );
                  return Draggable<String>(
                    data: tab.id,
                    dragAnchorStrategy: pointerDragAnchorStrategy,
                    feedback: Material(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: 220,
                        height: widget.height,
                        child: _TabSurface(
                          tab: tab,
                          selected: true,
                          elevated: true,
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(opacity: .35, child: tabChild),
                    onDragStarted: () => _lastGlobalPosition = null,
                    onDragUpdate: (details) {
                      _lastGlobalPosition = details.globalPosition;
                    },
                    onDragEnd: (details) async {
                      final callback = widget.onTearOff;
                      final position = _lastGlobalPosition ?? details.offset;
                      _lastGlobalPosition = null;
                      if (callback != null && _isOutsideStrip(position)) {
                        await callback(tab, position);
                      }
                    },
                    child: tabChild,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

class _TabSurface extends StatelessWidget {
  const _TabSurface({
    required this.tab,
    required this.selected,
    this.highlighted = false,
    this.elevated = false,
    this.onSelected,
    this.onClose,
  });

  final FdWorkspaceTab tab;
  final bool selected;
  final bool highlighted;
  final bool elevated;
  final VoidCallback? onSelected;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = selected
        ? scheme.surfaceContainerHighest
        : highlighted
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLow;
    return Material(
      color: background,
      elevation: elevated ? 4 : 0,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 112, maxWidth: 240),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 12, end: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tab.icon case final icon?) ...[
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    tab.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onClose != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Close tab',
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 16),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

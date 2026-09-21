import 'dart:async';

import 'package:flutter/material.dart';

import 'fd_tab_controller.dart';
import 'fd_workspace_tab.dart';

typedef FdTabTearOffCallback = Future<void> Function(
  FdWorkspaceTab tab,
  Offset globalPosition,
);

typedef FdTabCloseRequestedCallback = Future<bool> Function(
  FdWorkspaceTab tab,
);

typedef FdTabClosedCallback = void Function(FdWorkspaceTab tab);

class FdDraggableTabStrip extends StatefulWidget {
  const FdDraggableTabStrip({
    super.key,
    required this.controller,
    this.onTearOff,
    this.onCloseRequested,
    this.onClosed,
    this.height = 40,
    this.tearOffMargin = 12,
  });

  final FdTabController controller;
  final FdTabTearOffCallback? onTearOff;
  final FdTabCloseRequestedCallback? onCloseRequested;
  final FdTabClosedCallback? onClosed;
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

  void _reportTearOffError(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'flutter_design_workspace',
        context: ErrorDescription('while tearing off a workspace tab'),
      ),
    );
  }

  void _reportCloseError(Object error, StackTrace stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'flutter_design_workspace',
        context: ErrorDescription('while closing a workspace tab'),
      ),
    );
  }

  void _requestClose(FdWorkspaceTab tab) {
    final callback = widget.onCloseRequested;
    if (callback == null) {
      final removed = widget.controller.removeExact(tab);
      if (removed != null) widget.onClosed?.call(removed);
      return;
    }

    unawaited(
      (() async {
        try {
          if (!await callback(tab) || !mounted) return;
          final removed = widget.controller.removeExact(tab);
          if (removed != null) widget.onClosed?.call(removed);
        } catch (error, stack) {
          _reportCloseError(error, stack);
        }
      })(),
    );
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
            itemCount: tabs.isEmpty ? 0 : tabs.length * 2 + 1,
            itemBuilder: (context, itemIndex) {
              if (itemIndex.isEven) {
                return _InsertionTarget(
                  insertionIndex: itemIndex ~/ 2,
                  controller: widget.controller,
                  height: widget.height,
                );
              }

              final tab = tabs[itemIndex ~/ 2];
              final selected = widget.controller.selectedId == tab.id;
              final tabChild = _TabSurface(
                tab: tab,
                selected: selected,
                onSelected: () => widget.controller.select(tab.id),
                onClose: tab.canClose ? () => _requestClose(tab) : null,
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
                onDragEnd: (details) {
                  final callback = widget.onTearOff;
                  final position = _lastGlobalPosition ?? details.offset;
                  _lastGlobalPosition = null;
                  if (callback != null && _isOutsideStrip(position)) {
                    unawaited(
                      callback(tab, position).catchError(
                        (Object error, StackTrace stack) {
                          _reportTearOffError(error, stack);
                        },
                      ),
                    );
                  }
                },
                child: tabChild,
              );
            },
          ),
        );
      },
    );
  }
}

class _InsertionTarget extends StatelessWidget {
  const _InsertionTarget({
    required this.insertionIndex,
    required this.controller,
    required this.height,
  });

  final int insertionIndex;
  final FdTabController controller;
  final double height;

  @override
  Widget build(BuildContext context) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) =>
          controller.containsId(details.data),
      onAcceptWithDetails: (details) {
        controller.reorder(details.data, insertionIndex);
      },
      builder: (context, candidateData, rejectedData) {
        final highlighted = candidateData.isNotEmpty;
        return SizedBox(
          width: highlighted ? 18 : 10,
          height: height,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              width: highlighted ? 2 : 0,
              height: height - 10,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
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
    this.elevated = false,
    this.onSelected,
    this.onClose,
  });

  final FdWorkspaceTab tab;
  final bool selected;
  final bool elevated;
  final VoidCallback? onSelected;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final background = selected
        ? scheme.surfaceContainerHighest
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
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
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

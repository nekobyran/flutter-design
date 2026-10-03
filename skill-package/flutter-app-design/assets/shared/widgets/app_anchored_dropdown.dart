import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_fade_expand_transition.dart';

/// An item displayed in [AppAnchoredDropdown].
@immutable
class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.label,
    this.leading,
    this.icon,
    this.enabled = true,
    this.key,
  });

  /// The generic value represented by this item.
  final T value;

  /// The primary text label for this item.
  final String label;

  /// Optional leading widget, such as an icon.
  final Widget? leading;

  /// Optional leading icon widget (alias to [leading]).
  final Widget? icon;

  /// Whether this item can be selected.
  final bool enabled;

  /// Optional key for testing.
  final Key? key;

  /// The resolved leading icon widget.
  Widget? get leadingIcon => leading ?? icon;
}

/// An anchored dropdown menu implemented with [OverlayPortal] and
/// [AppCardMorphRevealTransition].
///
/// Features:
/// - In-place morphing from the trigger card [Rect] to the final menu [Rect] using [RectTween].
/// - Menu width is always exactly the trigger width.
/// - The currently selected item's screen position and size match the trigger card exactly.
/// - Other items stagger fade in/out based on distance from the selected index.
/// - Strictly reversible collapse animation retaining visible collapsing frames before dismissed.
/// - Micro-rounded corners for the menu surface (default 3dp, maximum 4dp) kept constant throughout morph.
/// - Reduced-motion settings snap directly to the final state.
/// - Does not use [MenuAnchor], [DropdownButton], or [PopupMenuButton].
class AppAnchoredDropdown<T> extends StatefulWidget {
  const AppAnchoredDropdown({
    super.key,
    required this.items,
    this.value,
    this.onSelected,
    this.triggerBuilder,
    this.placeholder = '请选择',
    this.label,
    this.leadingIcon,
    this.menuBorderRadius = 3.0,
    this.maxMenuHeight = 320.0,
    this.menuColor,
    this.elevation = 3.0,
    this.duration = const Duration(milliseconds: 200),
    this.reverseDuration = const Duration(milliseconds: 180),
    this.curve = Curves.easeOutCubic,
    this.reverseCurve = Curves.easeInCubic,
    this.enabled = true,
    this.triggerKey,
    this.menuKey,
    this.barrierKey,
    this.transitionKey,
  });

  /// The items available in the dropdown menu.
  final List<AppDropdownItem<T>> items;

  /// The currently selected value.
  final T? value;

  /// Callback when an item is selected.
  final ValueChanged<T>? onSelected;

  /// Custom builder for the trigger button. When null, a default button is built.
  final Widget Function(BuildContext context, VoidCallback toggle, bool isOpen)?
  triggerBuilder;

  /// Placeholder text displayed when no value is selected.
  final String placeholder;

  /// Optional label text displayed on the trigger.
  final String? label;

  /// Optional leading icon displayed on the trigger.
  final Widget? leadingIcon;

  /// Corner radius for the menu surface. Clamped to a maximum of 4dp, defaults to 3dp.
  final double menuBorderRadius;

  /// Maximum height of the dropdown menu before scrolling.
  final double maxMenuHeight;

  /// Surface color for the dropdown menu.
  final Color? menuColor;

  /// Elevation for the dropdown menu surface.
  final double elevation;

  /// Duration for the expand animation.
  final Duration duration;

  /// Duration for the collapse animation.
  final Duration? reverseDuration;

  /// Curve for the expand animation.
  final Curve curve;

  /// Curve for the collapse animation.
  final Curve? reverseCurve;

  /// Whether the dropdown is interactive.
  final bool enabled;

  /// Optional key for the trigger widget.
  final Key? triggerKey;

  /// Optional key for the menu container.
  final Key? menuKey;

  /// Optional key for the outside dismiss barrier.
  final Key? barrierKey;

  /// Optional key for the [AppCardMorphRevealTransition] widget.
  final Key? transitionKey;

  @override
  State<AppAnchoredDropdown<T>> createState() => AppAnchoredDropdownState<T>();
}

class AppAnchoredDropdownState<T> extends State<AppAnchoredDropdown<T>> {
  final OverlayPortalController _overlayController = OverlayPortalController();
  final GlobalKey _triggerKey = GlobalKey();

  bool _isOpen = false;
  bool _menuVisible = false;
  int? _activeAnchorIndex;
  double _triggerWidth = 0.0;
  double _triggerHeight = 0.0;
  Rect _triggerRect = Rect.zero;

  bool get isOpen => _isOpen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateTriggerGeometry(),
    );
  }

  @override
  void didUpdateWidget(covariant AppAnchoredDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateTriggerGeometry(),
    );
  }

  void _updateTriggerGeometry() {
    if (!mounted) return;
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize) {
      final size = renderBox.size;
      final origin = renderBox.localToGlobal(Offset.zero);
      final rect = origin & size;
      if (_triggerRect != rect ||
          _triggerWidth != size.width ||
          _triggerHeight != size.height) {
        setState(() {
          _triggerRect = rect;
          _triggerWidth = size.width;
          _triggerHeight = size.height;
        });
      }
    }
  }

  void toggle() {
    if (_isOpen) {
      close();
    } else {
      open();
    }
  }

  void open() {
    if (!widget.enabled) return;
    _updateTriggerGeometry();
    if (_isOpen) return;

    setState(() {
      _isOpen = true;
      _menuVisible = true;
      _activeAnchorIndex = _selectedIndexFor(widget.value);
    });
    if (!_overlayController.isShowing) {
      _overlayController.show();
    }
  }

  void close() {
    if (!_isOpen) return;
    setState(() {
      _isOpen = false;
      _menuVisible = false;
    });
  }

  void _handleItemSelected(AppDropdownItem<T> item) {
    if (!item.enabled) return;
    widget.onSelected?.call(item.value);
    close();
  }

  int _selectedIndexFor(T? value) {
    if (value == null) return 0;
    final index = widget.items.indexWhere((item) => item.value == value);
    return index >= 0 ? index : 0;
  }

  void _handleDismissed() {
    if (!_isOpen && _overlayController.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isOpen && _overlayController.isShowing) {
          _overlayController.hide();
          _activeAnchorIndex = null;
        }
      });
    }
  }

  Widget _buildDefaultTrigger(BuildContext context) {
    final theme = Theme.of(context);
    final selectedItem = widget.items.cast<AppDropdownItem<T>?>().firstWhere(
      (item) => item?.value == widget.value,
      orElse: () => null,
    );

    final displayText =
        selectedItem?.label ?? widget.label ?? widget.placeholder;

    final leading = selectedItem?.leadingIcon ?? widget.leadingIcon;
    final borderRadius = widget.menuBorderRadius.clamp(0.0, 4.0);

    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: BorderSide(
          color: _isOpen
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: _isOpen ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: widget.enabled ? toggle : null,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40.0),
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                IconTheme(
                  data: IconThemeData(
                    size: 18.0,
                    color: widget.enabled
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.disabledColor,
                  ),
                  child: leading,
                ),
                const SizedBox(width: 8.0),
              ],
              Expanded(
                child: Text(
                  displayText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: !widget.enabled
                        ? theme.disabledColor
                        : selectedItem != null
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8.0),
              AnimatedRotation(
                turns: _isOpen ? 0.5 : 0.0,
                duration: widget.duration,
                child: Icon(
                  Icons.arrow_drop_down,
                  size: 20.0,
                  color: widget.enabled
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.disabledColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final theme = Theme.of(context);
    final borderRadius = widget.menuBorderRadius.clamp(0.0, 4.0);

    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    final triggerOrigin =
        renderBox?.localToGlobal(Offset.zero) ?? _triggerRect.topLeft;
    final triggerSize = renderBox?.size ?? _triggerRect.size;
    final triggerRect = triggerOrigin & triggerSize;

    final triggerWidth = triggerRect.width > 0
        ? triggerRect.width
        : (_triggerWidth > 0 ? _triggerWidth : 200.0);
    final triggerHeight = triggerRect.height > 0
        ? triggerRect.height
        : (_triggerHeight > 0 ? _triggerHeight : 40.0);
    final rowHeight = triggerHeight > 0 ? triggerHeight : 40.0;
    const menuPadding = 4.0;

    final selectedIndex = _activeAnchorIndex ?? _selectedIndexFor(widget.value);
    final anchorIndex = selectedIndex
        .clamp(0, math.max(0, widget.items.length - 1))
        .toInt();
    final contentHeight = widget.items.length * rowHeight + menuPadding * 2;
    final viewportHeight = math.max(
      rowHeight,
      math.min(widget.maxMenuHeight, contentHeight),
    );
    final contentTop = menuPadding + anchorIndex * rowHeight;

    final baseSelectedOffset = contentTop.clamp(
      0.0,
      math.max(0.0, viewportHeight - rowHeight),
    );
    final screenHeight = MediaQuery.sizeOf(context).height;
    final safeTop = math.max(
      0.0,
      math.min(8.0, math.min(triggerRect.top, screenHeight)),
    );
    final menuTargetTop = math.max(
      safeTop,
      triggerRect.top - baseSelectedOffset,
    );
    final selectedOffset = triggerRect.top - menuTargetTop;
    final scrollOffset = math.max(0.0, contentTop - selectedOffset);

    final resolvedTriggerRect = Rect.fromLTWH(
      triggerRect.left,
      triggerRect.top,
      triggerWidth,
      triggerHeight,
    );
    final menuRect = Rect.fromLTWH(
      triggerRect.left,
      menuTargetTop,
      triggerWidth,
      viewportHeight,
    );

    final rectTween = RectTween(begin: resolvedTriggerRect, end: menuRect);
    final menuColor = widget.menuColor ?? theme.colorScheme.surfaceContainer;

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: FocusScope(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key:
                    widget.barrierKey ??
                    const ValueKey('app_anchored_dropdown_barrier'),
                behavior: HitTestBehavior.translucent,
                onTap: close,
              ),
            ),
            AppCardMorphRevealTransition(
              key:
                  widget.transitionKey ??
                  const ValueKey('app_anchored_dropdown_transition'),
              surfaceKey:
                  widget.menuKey ??
                  const ValueKey('app_anchored_dropdown_menu'),
              visible: _menuVisible,
              animateOnMount: true,
              rectTween: rectTween,
              duration: widget.duration,
              reverseDuration: widget.reverseDuration,
              curve: widget.curve,
              reverseCurve: widget.reverseCurve,
              color: menuColor,
              surfaceTintColor: theme.colorScheme.surfaceTint,
              elevation: widget.elevation,
              borderRadius: borderRadius,
              border: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                width: 1.0,
              ),
              onDismissed: _handleDismissed,
              builder: (context, progress) {
                return _AnchoredDropdownMenuScrollView(
                  height: viewportHeight,
                  initialScrollOffset: scrollOffset,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: menuPadding),
                    child: AppStaggeredFadeReveal(
                      progress: progress,
                      itemCount: widget.items.length,
                      anchorIndex: anchorIndex,
                      itemBuilder: (context, index, opacity) {
                        final item = widget.items[index];
                        return _buildMenuItem(
                          context,
                          item,
                          borderRadius,
                          rowHeight,
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    AppDropdownItem<T> item,
    double borderRadius,
    double rowHeight,
  ) {
    final theme = Theme.of(context);
    final isSelected = widget.value != null && widget.value == item.value;
    final itemKey =
        item.key ?? ValueKey('app_anchored_dropdown_item_${item.value}');
    final leading = item.leadingIcon;

    return SizedBox(
      height: rowHeight,
      child: Material(
        key: itemKey,
        color: isSelected
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
            : Colors.transparent,
        child: InkWell(
          onTap: item.enabled ? () => _handleItemSelected(item) : null,
          borderRadius: BorderRadius.circular(borderRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              children: [
                if (leading != null) ...[
                  IconTheme(
                    data: IconThemeData(
                      size: 18.0,
                      color: !item.enabled
                          ? theme.disabledColor
                          : isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    child: leading,
                  ),
                  const SizedBox(width: 8.0),
                ],
                Expanded(
                  child: Text(
                    item.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: !item.enabled
                          ? theme.disabledColor
                          : isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check,
                    size: 18.0,
                    color: theme.colorScheme.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trigger = widget.triggerBuilder != null
        ? widget.triggerBuilder!(context, toggle, _isOpen)
        : _buildDefaultTrigger(context);

    final resolvedTriggerKey =
        widget.triggerKey ?? const ValueKey('app_anchored_dropdown_trigger');

    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: OverlayPortal(
        controller: _overlayController,
        overlayChildBuilder: _buildOverlay,
        child: KeyedSubtree(
          key: _triggerKey,
          child: KeyedSubtree(key: resolvedTriggerKey, child: trigger),
        ),
      ),
    );
  }
}

class _AnchoredDropdownMenuScrollView extends StatefulWidget {
  const _AnchoredDropdownMenuScrollView({
    required this.height,
    required this.initialScrollOffset,
    required this.child,
  });

  final double height;
  final double initialScrollOffset;
  final Widget child;

  @override
  State<_AnchoredDropdownMenuScrollView> createState() =>
      _AnchoredDropdownMenuScrollViewState();
}

class _AnchoredDropdownMenuScrollViewState
    extends State<_AnchoredDropdownMenuScrollView> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController(
      initialScrollOffset: widget.initialScrollOffset,
    );
  }

  @override
  void didUpdateWidget(covariant _AnchoredDropdownMenuScrollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialScrollOffset != oldWidget.initialScrollOffset &&
        _controller.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.hasClients) return;
        _controller.jumpTo(
          widget.initialScrollOffset.clamp(
            _controller.position.minScrollExtent,
            _controller.position.maxScrollExtent,
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: SingleChildScrollView(
        controller: _controller,
        physics: const ClampingScrollPhysics(),
        child: widget.child,
      ),
    );
  }
}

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

/// An anchored dropdown menu implemented with [OverlayPortal], [LayerLink],
/// and [CompositedTransformFollower].
///
/// Features:
/// - In-place anchoring below the trigger with left-edge alignment and small spacing.
/// - Menu width matches trigger width, with support for [minWidth].
/// - Closes on outside click or Escape key, using [AppFadeExpandTransition]
///   so close uses the exact same fade + collapse animation as expand.
/// - Subtle micro-rounded corners for the menu surface (default 3dp, maximum 4dp).
/// - Supports label, leading icon, selection indicator, generic callback, and test keys.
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
    this.minWidth,
    this.menuSpacing = 4.0,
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

  /// Minimum width of the dropdown menu.
  final double? minWidth;

  /// Vertical spacing between the trigger bottom and menu top.
  final double menuSpacing;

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

  /// Optional key for the [AppFadeExpandTransition] widget.
  final Key? transitionKey;

  @override
  State<AppAnchoredDropdown<T>> createState() => AppAnchoredDropdownState<T>();
}

class AppAnchoredDropdownState<T> extends State<AppAnchoredDropdown<T>> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final GlobalKey _triggerKey = GlobalKey();

  bool _isOpen = false;
  bool _menuVisible = false;
  double _triggerWidth = 0.0;

  bool get isOpen => _isOpen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTriggerWidth());
  }

  @override
  void didUpdateWidget(covariant AppAnchoredDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateTriggerWidth());
  }

  void _updateTriggerWidth() {
    if (!mounted) return;
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize) {
      final width = renderBox.size.width;
      if (_triggerWidth != width) {
        setState(() {
          _triggerWidth = width;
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
    _updateTriggerWidth();
    if (_isOpen) return;

    setState(() {
      _isOpen = true;
      _menuVisible = true;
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

  void _handleDismissed() {
    if (!_isOpen && _overlayController.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isOpen && _overlayController.isShowing) {
          _overlayController.hide();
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
    final resolvedWidth = math.max(_triggerWidth, widget.minWidth ?? 0.0);
    final borderRadius = widget.menuBorderRadius.clamp(0.0, 4.0);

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
            Positioned(
              left: 0,
              top: 0,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: Alignment.bottomLeft,
                followerAnchor: Alignment.topLeft,
                offset: Offset(0, widget.menuSpacing),
                child: SizedBox(
                  width: resolvedWidth > 0 ? resolvedWidth : null,
                  child: AppFadeExpandTransition(
                    key:
                        widget.transitionKey ??
                        const ValueKey('app_anchored_dropdown_transition'),
                    visible: _menuVisible,
                    animateOnMount: true,
                    duration: widget.duration,
                    reverseDuration: widget.reverseDuration,
                    curve: widget.curve,
                    reverseCurve: widget.reverseCurve,
                    onDismissed: _handleDismissed,
                    child: _buildMenuContent(context, borderRadius),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuContent(BuildContext context, double borderRadius) {
    final theme = Theme.of(context);
    final menuColor = widget.menuColor ?? theme.colorScheme.surfaceContainer;

    return Material(
      key: widget.menuKey ?? const ValueKey('app_anchored_dropdown_menu'),
      elevation: widget.elevation,
      color: menuColor,
      surfaceTintColor: theme.colorScheme.surfaceTint,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: widget.maxMenuHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in widget.items)
                _buildMenuItem(context, item, borderRadius),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    AppDropdownItem<T> item,
    double borderRadius,
  ) {
    final theme = Theme.of(context);
    final isSelected = widget.value != null && widget.value == item.value;
    final itemKey =
        item.key ?? ValueKey('app_anchored_dropdown_item_${item.value}');
    final leading = item.leadingIcon;

    return Material(
      key: itemKey,
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
          : Colors.transparent,
      child: InkWell(
        onTap: item.enabled ? () => _handleItemSelected(item) : null,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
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
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: !item.enabled
                        ? theme.disabledColor
                        : isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check, size: 18.0, color: theme.colorScheme.primary),
            ],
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
        child: CompositedTransformTarget(
          link: _layerLink,
          child: KeyedSubtree(
            key: _triggerKey,
            child: KeyedSubtree(key: resolvedTriggerKey, child: trigger),
          ),
        ),
      ),
    );
  }
}

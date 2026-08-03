import 'package:flutter/material.dart';

import 'adaptive_action_menu.dart';

@immutable
final class AppMultiSelectAction {
  const AppMultiSelectAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool destructive;
}

/// Desktop uses a menu; mobile uses a square, full-width bottom action bar.
class AppAdaptiveMultiSelectActionBar extends StatefulWidget {
  const AppAdaptiveMultiSelectActionBar({
    super.key,
    required this.selectedCount,
    required this.totalCount,
    required this.onToggleSelectAll,
    required this.actions,
    this.platform,
    this.selectAllLabel = '全选',
    this.clearSelectionLabel = '取消全选',
    this.selectedCountLabel,
  });

  final int selectedCount;
  final int totalCount;
  final VoidCallback? onToggleSelectAll;
  final List<AppMultiSelectAction> actions;
  final TargetPlatform? platform;
  final String selectAllLabel;
  final String clearSelectionLabel;
  final String Function(int count)? selectedCountLabel;

  @override
  State<AppAdaptiveMultiSelectActionBar> createState() =>
      _AppAdaptiveMultiSelectActionBarState();
}

class _AppAdaptiveMultiSelectActionBarState
    extends State<AppAdaptiveMultiSelectActionBar> {
  final ScrollController _scrollController = ScrollController();
  bool _hasHiddenActions = false;

  bool get _allSelected =>
      widget.totalCount > 0 && widget.selectedCount >= widget.totalCount;

  String get _countLabel =>
      widget.selectedCountLabel?.call(widget.selectedCount) ??
      '已选 ${widget.selectedCount}';

  bool _isDesktop(BuildContext context) {
    final platform = widget.platform ?? Theme.of(context).platform;
    return switch (platform) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux => true,
      _ => false,
    };
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateOverflow);
    _scheduleOverflowUpdate();
  }

  @override
  void didUpdateWidget(covariant AppAdaptiveMultiSelectActionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actions.length != widget.actions.length) {
      _scheduleOverflowUpdate();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_updateOverflow)
      ..dispose();
    super.dispose();
  }

  void _scheduleOverflowUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateOverflow());
  }

  void _updateOverflow() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    final next =
        position.maxScrollExtent > 0 &&
        position.pixels < position.maxScrollExtent - 1;
    if (next != _hasHiddenActions) {
      setState(() => _hasHiddenActions = next);
    }
  }

  void _showNextActions() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final target = (position.pixels + position.viewportDimension * 0.72).clamp(
      0.0,
      position.maxScrollExtent,
    );
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _isDesktop(context) ? _buildDesktop(context) : _buildMobile(context);
  }

  Widget _buildDesktop(BuildContext context) {
    return AppAdaptiveActionMenu(
      platform: widget.platform,
      semanticLabel: _countLabel,
      entries: [
        AppActionMenuItem(
          label: _allSelected
              ? widget.clearSelectionLabel
              : widget.selectAllLabel,
          icon: _allSelected
              ? Icons.deselect_rounded
              : Icons.select_all_rounded,
          onPressed: widget.onToggleSelectAll,
        ),
        if (widget.actions.isNotEmpty) const AppActionMenuDivider(),
        for (final action in widget.actions)
          AppActionMenuItem(
            label: action.label,
            icon: action.icon,
            onPressed: action.onPressed,
            destructive: action.destructive,
          ),
      ],
      builder: (context, showMenu) => TextButton.icon(
        onPressed: showMenu,
        icon: const Icon(Icons.checklist_rounded),
        label: Text(_countLabel),
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final barColor =
        Theme.of(context).navigationBarTheme.backgroundColor ??
        colors.surfaceContainer;
    return Material(
      color: barColor,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 64,
          child: Row(
            children: [
              const SizedBox(width: 8),
              TextButton(
                onPressed: widget.onToggleSelectAll,
                child: Text(
                  _allSelected
                      ? widget.clearSelectionLabel
                      : widget.selectAllLabel,
                  style: TextStyle(color: colors.primary),
                ),
              ),
              Text(
                _countLabel,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ListView.separated(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  itemCount: widget.actions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 4),
                  itemBuilder: (context, index) {
                    final action = widget.actions[index];
                    final foreground = action.destructive
                        ? colors.error
                        : colors.onSurface;
                    return Tooltip(
                      message: action.label,
                      triggerMode: TooltipTriggerMode.longPress,
                      child: IconButton(
                        tooltip: null,
                        onPressed: action.onPressed,
                        color: foreground,
                        icon: Icon(action.icon),
                      ),
                    );
                  },
                ),
              ),
              if (_hasHiddenActions)
                IconButton(
                  onPressed: _showNextActions,
                  tooltip: '更多操作',
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

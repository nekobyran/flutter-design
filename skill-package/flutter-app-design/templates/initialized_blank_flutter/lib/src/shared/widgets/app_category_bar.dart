import 'package:flutter/material.dart';

class AppCategoryBar extends StatefulWidget {
  const AppCategoryBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.actions = const [],
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<Widget> actions;

  @override
  State<AppCategoryBar> createState() => _AppCategoryBarState();
}

class _AppCategoryBarState extends State<AppCategoryBar>
    with SingleTickerProviderStateMixin {
  late TabController _controller;

  @override
  void initState() {
    super.initState();
    _createController();
  }

  @override
  void didUpdateWidget(covariant AppCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _controller.dispose();
      _createController();
    } else if (_controller.index != widget.selectedIndex) {
      _controller.animateTo(widget.selectedIndex);
    }
  }

  void _createController() {
    _controller = TabController(
      length: widget.labels.length,
      initialIndex: widget.selectedIndex,
      animationDuration: const Duration(milliseconds: 220),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w500,
    );
    return Material(
      color: colors.surface,
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(
              child: TabBar(
                key: const ValueKey('app-category-tab-bar'),
                controller: _controller,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                indicatorSize: TabBarIndicatorSize.label,
                indicator: UnderlineTabIndicator(
                  borderSide: BorderSide(color: colors.primary, width: 3),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
                dividerColor: Colors.transparent,
                labelColor: colors.primary,
                unselectedLabelColor: colors.onSurfaceVariant,
                labelStyle: style,
                unselectedLabelStyle: style,
                tabs: [for (final label in widget.labels) Tab(text: label)],
                onTap: widget.onSelected,
              ),
            ),
            if (widget.actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: widget.actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

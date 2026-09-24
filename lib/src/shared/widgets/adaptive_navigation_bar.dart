import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';
import '../../theme/app_theme.dart';

class AppDestination {
  const AppDestination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppNavigationQuickAction {
  const AppNavigationQuickAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
}

class AppAdaptiveNavigationController extends ValueNotifier<int> {
  AppAdaptiveNavigationController({int initialIndex = 0}) : super(initialIndex);

  void select(int index) {
    if (index == value) return;
    value = index;
  }
}

class AppAdaptiveNavigationBar extends StatelessWidget {
  const AppAdaptiveNavigationBar({
    super.key,
    required this.destinations,
    required this.child,
    this.controller,
    this.selectedIndex,
    this.onDestinationSelected,
    this.appTitle = 'Luma UI Lab',
    this.appIcon = Icons.auto_awesome_rounded,
    this.quickActions = const <AppNavigationQuickAction>[],
    this.showTitle = true,
    this.surfaceColor,
    this.outlineColor,
  }) : assert(
         controller != null || selectedIndex != null,
         'Provide either controller or selectedIndex.',
       );

  static const sidebarCompactWidth = 232.0;
  static const sidebarExpandedWidth = 264.0;
  static const sidebarIconOnlyWidth = 72.0;
  static const sidebarWideBreakpoint = 1200.0;
  static const sidebarRadius = 12.0;
  static const navigationItemHeight = 48.0;
  static const bottomBarHeight = 72.0;

  final List<AppDestination> destinations;
  final Widget child;
  final AppAdaptiveNavigationController? controller;
  final int? selectedIndex;
  final ValueChanged<int>? onDestinationSelected;
  final String appTitle;
  final IconData appIcon;
  final List<AppNavigationQuickAction> quickActions;
  final bool showTitle;
  final Color? surfaceColor;
  final Color? outlineColor;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) {
      return _buildForIndex(context, selectedIndex!);
    }
    return ValueListenableBuilder<int>(
      valueListenable: controller,
      builder: (context, index, _) => _buildForIndex(context, index),
    );
  }

  Widget _buildForIndex(BuildContext context, int index) {
    final media = MediaQuery.of(context);
    final theme = Theme.of(context);
    final isDesktop = switch (theme.platform) {
      TargetPlatform.windows ||
      TargetPlatform.linux ||
      TargetPlatform.macOS => true,
      _ => false,
    };
    final sidebar = isDesktop || media.orientation == Orientation.landscape;
    final iconOnlySidebar =
        isDesktop &&
        (media.orientation == Orientation.portrait ||
            media.size.width < sidebarWideBreakpoint);
    final scheme = theme.colorScheme;
    final hierarchy = theme.extension<AppSurfaceHierarchy>();
    final surface =
        surfaceColor ??
        hierarchy?.navigationSurface ??
        scheme.surfaceContainerLow;
    final outline =
        outlineColor ?? hierarchy?.navigationOutline ?? scheme.outlineVariant;
    final selectionSurface =
        hierarchy?.navigationSelectionSurface ?? scheme.secondaryContainer;
    final selectionForeground =
        hierarchy?.navigationSelectionForeground ?? scheme.onSecondaryContainer;

    final body = Row(
      children: [
        if (sidebar)
          _NavigationSidebar(
            destinations: destinations,
            selectedIndex: index,
            onSelected: _select,
            title: appTitle,
            appIcon: appIcon,
            showTitle: showTitle && !iconOnlySidebar,
            quickActions: quickActions,
            compact: iconOnlySidebar,
            width: iconOnlySidebar
                ? sidebarIconOnlyWidth
                : media.size.width >= sidebarWideBreakpoint
                ? sidebarExpandedWidth
                : sidebarCompactWidth,
            surface: surface,
            outline: outline,
            selectionSurface: selectionSurface,
            selectionForeground: selectionForeground,
          ),
        Expanded(child: child),
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: body,
      bottomNavigationBar: sidebar
          ? null
          : _BottomNavigationBar(
              destinations: destinations,
              selectedIndex: index,
              onSelected: _select,
              surface: surface,
              outline: outline,
              selectionSurface: selectionSurface,
              selectionForeground: selectionForeground,
            ),
    );
  }

  void _select(int index) {
    controller?.select(index);
    onDestinationSelected?.call(index);
  }
}

class _NavigationSidebar extends StatelessWidget {
  const _NavigationSidebar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.title,
    required this.appIcon,
    required this.showTitle,
    required this.quickActions,
    required this.compact,
    required this.width,
    required this.surface,
    required this.outline,
    required this.selectionSurface,
    required this.selectionForeground,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String title;
  final IconData appIcon;
  final bool showTitle;
  final List<AppNavigationQuickAction> quickActions;
  final bool compact;
  final double width;
  final Color surface;
  final Color outline;
  final Color selectionSurface;
  final Color selectionForeground;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('app-adaptive-navigation-sidebar'),
      color: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(AppAdaptiveNavigationBar.sidebarRadius),
          bottomRight: Radius.circular(AppAdaptiveNavigationBar.sidebarRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ColoredBox(
        key: const ValueKey('app-navigation-acrylic-tint'),
        color: surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: outline.withValues(alpha: .55)),
            ),
          ),
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: SafeArea(
              right: false,
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SidebarHeader(
                      title: title,
                      appIcon: appIcon,
                      showTitle: showTitle,
                    ),
                    if (quickActions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      for (final action in quickActions) ...[
                        _QuickActionCapsule(
                          action: action,
                          selectionSurface: selectionSurface,
                          selectionForeground: selectionForeground,
                          compact: compact,
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                    const SizedBox(height: 8),
                    Expanded(
                      child: _SidebarDestinations(
                        destinations: destinations,
                        selectedIndex: selectedIndex,
                        onSelected: onSelected,
                        selectionSurface: selectionSurface,
                        selectionForeground: selectionForeground,
                        iconOnly: compact,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({
    required this.title,
    required this.appIcon,
    required this.showTitle,
  });

  final String title;
  final IconData appIcon;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = Icon(
      appIcon,
      key: const ValueKey('app-navigation-sidebar-app-icon'),
      size: 28,
      color: scheme.primary,
    );
    return Semantics(
      header: true,
      label: title,
      child: SizedBox(
        key: const ValueKey('app-navigation-sidebar-header'),
        height: 40,
        child: showTitle
            ? Row(
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      key: const ValueKey('app-navigation-sidebar-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              )
            : Center(child: icon),
      ),
    );
  }
}

class _QuickActionCapsule extends StatelessWidget {
  const _QuickActionCapsule({
    required this.action,
    required this.selectionSurface,
    required this.selectionForeground,
    required this.compact,
  });

  final AppNavigationQuickAction action;
  final Color selectionSurface;
  final Color selectionForeground;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      child: Material(
        key: const ValueKey('app-navigation-quick-action-surface'),
        color: selectionSurface,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('app-navigation-search'),
          onTap: action.onPressed,
          borderRadius: BorderRadius.circular(compact ? 14 : 999),
          child: Tooltip(
            message: compact ? action.label : '',
            child: Padding(
              padding: compact
                  ? const EdgeInsets.all(12)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: compact
                  ? Center(
                      child: Icon(
                        action.icon,
                        size: 20,
                        color: selectionForeground,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(action.icon, size: 20, color: selectionForeground),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            action.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: selectionForeground,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarDestinations extends StatelessWidget {
  const _SidebarDestinations({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.selectionSurface,
    required this.selectionForeground,
    required this.iconOnly,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color selectionSurface;
  final Color selectionForeground;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const ValueKey('app-navigation-sidebar-destinations'),
      children: [
        _AnimatedNavigationIndicator(
          selectedIndex: selectedIndex,
          offset: Offset(
            0,
            selectedIndex * AppAdaptiveNavigationBar.navigationItemHeight,
          ),
          left: 0,
          right: 0,
          top: 0,
          height: AppAdaptiveNavigationBar.navigationItemHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: DecoratedBox(
              key: const ValueKey('app-navigation-selection-surface'),
              decoration: BoxDecoration(
                color: selectionSurface,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Column(
          children: [
            for (var index = 0; index < destinations.length; index++)
              _NavigationButton(
                destination: destinations[index],
                selected: index == selectedIndex,
                horizontal: true,
                iconOnly: iconOnly,
                selectedForeground: selectionForeground,
                onPressed: () => onSelected(index),
              ),
          ],
        ),
      ],
    );
  }
}

class _BottomNavigationBar extends StatelessWidget {
  const _BottomNavigationBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.surface,
    required this.outline,
    required this.selectionSurface,
    required this.selectionForeground,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color surface;
  final Color outline;
  final Color selectionSurface;
  final Color selectionForeground;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('app-adaptive-navigation-bottom-bar'),
      color: Colors.transparent,
      clipBehavior: Clip.hardEdge,
      child: ColoredBox(
        key: const ValueKey('app-navigation-bottom-acrylic-tint'),
        color: surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: outline.withValues(alpha: .55)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: AppAdaptiveNavigationBar.bottomBarHeight,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final itemWidth = constraints.maxWidth / destinations.length;
                  return Stack(
                    children: [
                      _AnimatedNavigationIndicator(
                        selectedIndex: selectedIndex,
                        offset: Offset(selectedIndex * itemWidth, 0),
                        left: 8,
                        top: 8,
                        width: itemWidth - 16,
                        height: 40,
                        child: DecoratedBox(
                          key: const ValueKey(
                            'app-navigation-selection-surface',
                          ),
                          decoration: BoxDecoration(
                            color: selectionSurface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (
                            var index = 0;
                            index < destinations.length;
                            index++
                          )
                            Expanded(
                              child: _NavigationButton(
                                destination: destinations[index],
                                selected: index == selectedIndex,
                                horizontal: false,
                                iconOnly: false,
                                selectedForeground: selectionForeground,
                                onPressed: () => onSelected(index),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paint-only indicator translation keeps page layout out of the navigation
/// animation frame loop.
class _AnimatedNavigationIndicator extends StatefulWidget {
  const _AnimatedNavigationIndicator({
    required this.selectedIndex,
    required this.offset,
    required this.child,
    this.left,
    this.top,
    this.right,
    this.width,
    this.height,
  });

  final int selectedIndex;
  final Offset offset;
  final Widget child;
  final double? left;
  final double? top;
  final double? right;
  final double? width;
  final double? height;

  @override
  State<_AnimatedNavigationIndicator> createState() =>
      _AnimatedNavigationIndicatorState();
}

class _AnimatedNavigationIndicatorState
    extends State<_AnimatedNavigationIndicator> {
  bool _reverse = false;

  @override
  void didUpdateWidget(covariant _AnimatedNavigationIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _reverse = widget.selectedIndex < oldWidget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final spec = AppMotionTokens.navigationIndicator;
    return Positioned(
      left: widget.left,
      top: widget.top,
      right: widget.right,
      width: widget.width,
      height: widget.height,
      child: TweenAnimationBuilder<Offset>(
        key: const ValueKey('app-navigation-indicator'),
        tween: Tween<Offset>(end: widget.offset),
        duration: spec.durationFor(
          reverse: _reverse,
          reduceMotion: reduceMotion,
        ),
        curve: spec.curveFor(reverse: _reverse),
        builder: (context, offset, child) => Transform.translate(
          key: const ValueKey('app-navigation-indicator-transform'),
          offset: offset,
          child: child,
        ),

        child: RepaintBoundary(child: widget.child),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.destination,
    required this.selected,
    required this.horizontal,
    required this.iconOnly,
    required this.selectedForeground,
    required this.onPressed,
  });

  final AppDestination destination;
  final bool selected;
  final bool horizontal;
  final bool iconOnly;
  final Color selectedForeground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotionTokens.navigationContent.durationFor(
      reverse: !selected,
      reduceMotion: reduceMotion,
    );
    final color = selected ? selectedForeground : scheme.onSurfaceVariant;
    final icon = selected ? destination.selectedIcon : destination.icon;
    final animatedIcon = TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: duration,
      curve: AppMotionTokens.navigationContent.curve,
      builder: (context, value, _) => Icon(icon, size: 22, color: value),
    );

    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      child: SizedBox(
        height: AppAdaptiveNavigationBar.navigationItemHeight,
        child: InkWell(
          key: ValueKey('app-navigation-destination-${destination.label}'),
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: horizontal && !iconOnly
                ? const EdgeInsets.symmetric(horizontal: 14)
                : const EdgeInsets.symmetric(horizontal: 4),
            child: iconOnly
                ? Tooltip(
                    message: destination.label,
                    child: Center(child: animatedIcon),
                  )
                : horizontal
                ? Row(
                    children: [
                      animatedIcon,
                      const SizedBox(width: 12),
                      Expanded(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          curve: AppMotionTokens.navigationContent.curve,
                          style: Theme.of(context).textTheme.labelLarge!
                              .copyWith(
                                color: color,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                          child: Text(
                            destination.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      animatedIcon,
                      const SizedBox(height: 3),
                      AnimatedDefaultTextStyle(
                        duration: duration,
                        curve: AppMotionTokens.navigationContent.curve,
                        style: Theme.of(context).textTheme.labelSmall!.copyWith(
                          color: color,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

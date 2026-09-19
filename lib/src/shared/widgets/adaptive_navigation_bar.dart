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
    this.surfaceColor,
    this.outlineColor,
  }) : assert(
         controller != null || selectedIndex != null,
         'Provide either controller or selectedIndex.',
       );

  static const sidebarCompactWidth = 232.0;
  static const sidebarExpandedWidth = 264.0;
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
    final sidebar = media.orientation == Orientation.landscape;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hierarchy = theme.extension<AppSurfaceHierarchy>();
        final surface =
        surfaceColor ??
        hierarchy?.navigationSurface ??
        scheme.surfaceContainerLow.withValues(alpha: 1);

    final outline =
        outlineColor ?? hierarchy?.navigationOutline ?? scheme.outlineVariant;

    final body = Row(
      children: [
        if (sidebar)
          _NavigationSidebar(
            destinations: destinations,
            selectedIndex: index,
            onSelected: _select,
            title: appTitle,
            appIcon: appIcon,
            quickActions: quickActions,
            width: media.size.width >= sidebarWideBreakpoint
                ? sidebarExpandedWidth
                : sidebarCompactWidth,
            surface: surface,
            outline: outline,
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
    required this.quickActions,
    required this.width,
    required this.surface,
    required this.outline,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final String title;
  final IconData appIcon;
  final List<AppNavigationQuickAction> quickActions;
  final double width;
  final Color surface;
  final Color outline;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const ValueKey('app-adaptive-navigation-sidebar'),
      color: surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: outline.withValues(alpha: .55)),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(AppAdaptiveNavigationBar.sidebarRadius),
          bottomRight: Radius.circular(AppAdaptiveNavigationBar.sidebarRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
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
                _SidebarHeader(title: title, appIcon: appIcon),
                if (quickActions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final action in quickActions) ...[
                    _QuickActionCapsule(action: action),
                    const SizedBox(height: 8),
                  ],
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: _SidebarDestinations(
                    destinations: destinations,
                    selectedIndex: selectedIndex,
                    onSelected: onSelected,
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

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({required this.title, required this.appIcon});

  final String title;
  final IconData appIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      header: true,
      label: title,
      child: Row(
        key: const ValueKey('app-navigation-sidebar-header'),
        children: [
          Icon(appIcon, size: 28, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCapsule extends StatelessWidget {
  const _QuickActionCapsule({required this.action});

  final AppNavigationQuickAction action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: action.label,
      child: Material(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('app-navigation-search'),
          onTap: action.onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(action.icon, size: 20, color: scheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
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

class _SidebarDestinations extends StatelessWidget {
  const _SidebarDestinations({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      key: const ValueKey('app-navigation-sidebar-destinations'),
      children: [
        _AnimatedNavigationIndicator(
          selectedIndex: selectedIndex,
          left: 0,
          right: 0,
          top: selectedIndex * AppAdaptiveNavigationBar.navigationItemHeight,
          height: AppAdaptiveNavigationBar.navigationItemHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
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
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color surface;
  final Color outline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      key: const ValueKey('app-adaptive-navigation-bottom-bar'),
      color: surface,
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
                    left: selectedIndex * itemWidth + 8,
                    top: 8,
                    width: itemWidth - 16,
                    height: 40,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),

                  Row(
                    children: [
                      for (var index = 0; index < destinations.length; index++)
                        Expanded(
                          child: _NavigationButton(
                            destination: destinations[index],
                            selected: index == selectedIndex,
                            horizontal: false,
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
    );
  }
}

class _AnimatedNavigationIndicator extends StatefulWidget {
  const _AnimatedNavigationIndicator({
    required this.selectedIndex,
    required this.child,
    this.left,
    this.top,
    this.right,

    this.width,
    this.height,
  });

  final int selectedIndex;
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
    return AnimatedPositioned(
      key: const ValueKey('app-navigation-indicator'),
      duration: spec.durationFor(reverse: _reverse, reduceMotion: reduceMotion),
      curve: spec.curveFor(reverse: _reverse),
      left: widget.left,
      top: widget.top,
      right: widget.right,

      width: widget.width,
      height: widget.height,
      child: widget.child,
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.destination,
    required this.selected,
    required this.horizontal,
    required this.onPressed,
  });

  final AppDestination destination;
  final bool selected;
  final bool horizontal;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scheme = Theme.of(context).colorScheme;
    final duration = AppMotionTokens.navigationContent.durationFor(
      reverse: !selected,
      reduceMotion: reduceMotion,
    );
    final color = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final icon = selected ? destination.selectedIcon : destination.icon;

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
            padding: horizontal
                ? const EdgeInsets.symmetric(horizontal: 14)
                : const EdgeInsets.symmetric(horizontal: 4),
            child: horizontal
                ? Row(
                    children: [
                      TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: color),
                        duration: duration,
                        curve: AppMotionTokens.navigationContent.curve,
                        builder: (context, value, _) =>
                            Icon(icon, size: 22, color: value),
                      ),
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
                      TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: color),
                        duration: duration,
                        curve: AppMotionTokens.navigationContent.curve,
                        builder: (context, value, _) =>
                            Icon(icon, size: 22, color: value),
                      ),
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

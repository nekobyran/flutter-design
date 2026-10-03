import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';
import '../../theme/app_theme.dart';
import '../platform/app_platform_profile.dart';
import 'app_acrylic_material.dart';
import 'app_vertical_split_ratio_handle.dart';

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

/// Keeps top-level navigation destinations alive while fading and moving them
/// along the same axis as the navigation surface. Destinations after the
/// current one rest slightly below/right; destinations before it rest slightly
/// above/left. Selecting a destination therefore produces directional motion
/// without turning top-level navigation into a full-page slide transition.
class AppNavigationPageStack extends StatelessWidget {
  const AppNavigationPageStack({
    super.key,
    required this.selectedIndex,
    required this.pages,
    required this.axis,
    this.keyPrefix = 'app-navigation-page',
  }) : assert(pages.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < pages.length);

  static const travel = 12.0;

  final int selectedIndex;
  final List<Widget> pages;
  final Axis axis;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final spec = AppMotionTokens.navigationContent;
    final duration = spec.durationFor(
      reverse: false,
      reduceMotion: reduceMotion,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        for (var pageIndex = 0; pageIndex < pages.length; pageIndex++)
          AnimatedOpacity(
            key: ValueKey('$keyPrefix-$pageIndex'),
            opacity: pageIndex == selectedIndex ? 1 : 0,
            duration: duration,
            curve: spec.curve,
            child: AnimatedContainer(
              key: ValueKey('$keyPrefix-offset-$pageIndex'),
              duration: duration,
              curve: spec.curve,
              transform: Matrix4.translationValues(
                axis == Axis.horizontal
                    ? _travelFor(pageIndex, selectedIndex)
                    : 0,
                axis == Axis.vertical
                    ? _travelFor(pageIndex, selectedIndex)
                    : 0,
                0,
              ),
              child: IgnorePointer(
                ignoring: pageIndex != selectedIndex,
                child: ExcludeFocus(
                  excluding: pageIndex != selectedIndex,
                  child: TickerMode(
                    enabled: pageIndex == selectedIndex,
                    child: ExcludeSemantics(
                      excluding: pageIndex != selectedIndex,
                      child: pages[pageIndex],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  static double _travelFor(int pageIndex, int selectedIndex) {
    if (pageIndex == selectedIndex) return 0;
    return pageIndex > selectedIndex ? travel : -travel;
  }
}

class AppAdaptiveNavigationBar extends StatelessWidget {
  const AppAdaptiveNavigationBar({
    super.key,
    required this.destinations,
    this.child,
    this.pages,
    this.controller,
    this.selectedIndex,
    this.onDestinationSelected,
    this.appTitle = 'Luma UI Lab',
    this.appIcon = Icons.auto_awesome_rounded,
    this.quickActions = const <AppNavigationQuickAction>[],
    this.showTitle = true,
    this.surfaceColor,
    this.outlineColor,
    this.sidebarResizable = false,
    this.initialSidebarWidth,
    this.onSidebarWidthChanged,
  }) : assert(
         controller != null || selectedIndex != null,
         'Provide either controller or selectedIndex.',
       ),
       assert(
         (child == null) != (pages == null),
         'Provide either child or pages, but not both.',
       ),
       assert(
         pages == null || pages.length == destinations.length,
         'pages must match destinations length.',
       );

  /// Desktop sidebar width when the rail is compact (icon-only breakpoint).
  static const sidebarCompactWidth = 196.0;

  /// Desktop sidebar width when destinations show their labels.
  static const sidebarExpandedWidth = 224.0;

  /// Desktop sidebar width when only icons fit.
  static const sidebarIconOnlyWidth = 60.0;

  /// Drag band for the desktop navigation sidebar.
  ///
  /// The band starts at the compact width so dragging can never produce a rail
  /// narrower than the label-bearing baseline, and stops before the sidebar
  /// starts to crowd the page content on a 1280 wide desktop window.
  static const sidebarResizableMinWidth = sidebarCompactWidth;
  static const sidebarResizableMaxWidth = 320.0;

  static const sidebarWideBreakpoint = 1200.0;
  static const sidebarRadius = 10.0;

  /// Native desktop platforms use the sidebar. On Web the browser User-Agent
  /// decides the presentation: desktop UA => desktop, mobile UA => mobile.
  static bool usesDesktopNavigation({
    required bool isWeb,
    required TargetPlatform platform,
    String? webUserAgent,
  }) {
    return AppPlatformProfile.usesDesktopLayout(
      isWeb: isWeb,
      platform: platform,
      webUserAgent: webUserAgent,
    );
  }

  /// Height of one destination row; matches the 36 dp desktop row rhythm.
  static const navigationItemHeight = 36.0;

  static const bottomBarHeight = 72.0;

  /// Horizontal inset of the sidebar content from its own edges.
  static const sidebarHorizontalInset = 10.0;

  /// Vertical inset of the sidebar content from its own edges.
  static const sidebarVerticalInset = 10.0;

  /// Gap between the sidebar header and the first block below it.
  static const sidebarBlockGap = 8.0;

  /// Gap between stacked quick-action capsules.
  static const sidebarCapsuleGap = 6.0;

  /// Height of the sidebar header row (app icon plus title).
  static const sidebarHeaderHeight = 32.0;

  /// Size of the app icon painted in the sidebar header.
  static const sidebarHeaderIconSize = 22.0;

  /// Icon size inside a destination row.
  static const navigationIconSize = 18.0;

  /// Icon size inside a quick-action capsule.
  static const quickActionIconSize = 18.0;

  /// Corner radius of a destination row.
  static const navigationItemRadius = 10.0;

  /// Desktop sidebar interaction state-layer opacities.
  static const navigationHoverOpacity = .14;
  static const navigationFocusOpacity = .14;
  static const navigationPressedOpacity = .18;

  final List<AppDestination> destinations;
  final Widget? child;
  final List<Widget>? pages;
  final AppAdaptiveNavigationController? controller;
  final int? selectedIndex;
  final ValueChanged<int>? onDestinationSelected;
  final String appTitle;
  final IconData appIcon;
  final List<AppNavigationQuickAction> quickActions;
  final bool showTitle;
  final Color? surfaceColor;
  final Color? outlineColor;

  /// Whether the desktop sidebar exposes the package drag handle.
  ///
  /// Desktop navigation is the only form that owns a wide sidebar; the mobile
  /// bottom bar and the icon-only rail keep their fixed widths because there is
  /// no meaningful range to drag inside.
  final bool sidebarResizable;

  /// Sidebar width restored by the host before the user drags.
  final double? initialSidebarWidth;

  /// Reports the width the user settled on so the host can remember it.
  final ValueChanged<double>? onSidebarWidthChanged;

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
    final desktopNavigation = usesDesktopNavigation(
      isWeb: kIsWeb,
      platform: theme.platform,
    );
    final sidebar =
        desktopNavigation || media.orientation == Orientation.landscape;
    final iconOnlySidebar =
        desktopNavigation &&
        (media.orientation == Orientation.portrait ||
            media.size.width < sidebarWideBreakpoint);
    final scheme = theme.colorScheme;
    final hierarchy = theme.extension<AppSurfaceHierarchy>();

    // The navigation fill is a layer *above* the window root, never the layer
    // that touches the bare desktop, so its alpha comes from the theme token
    // alone. That keeps one source of truth: the theme already drops the fill to
    // a translucent tint only while the window is in backdrop mode, and the
    // root fill is what decides whether the material is revealed at all.
    final surface =
        surfaceColor ??
        hierarchy?.navigationSurface ??
        scheme.surfaceContainerLow;
    final outline =
        outlineColor ?? hierarchy?.navigationOutline ?? scheme.outlineVariant;
    final selectionForeground =
        hierarchy?.navigationSelectionForeground ?? scheme.onSecondaryContainer;
    final selectionSurface = Color.alphaBlend(
      selectionForeground.withValues(
        alpha: scheme.brightness == Brightness.dark ? .14 : .10,
      ),
      hierarchy?.navigationSelectionSurface ?? scheme.secondaryContainer,
    );

    final targetSidebarWidth = iconOnlySidebar
        ? sidebarIconOnlyWidth
        : media.size.width >= sidebarWideBreakpoint
        ? sidebarExpandedWidth
        : sidebarCompactWidth;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final content = pages == null
        ? child!
        : AppNavigationPageStack(
            selectedIndex: index,
            pages: pages!,
            axis: sidebar ? Axis.vertical : Axis.horizontal,
          );

    final body = sidebar
        ? _ResizableNavigationSidebar(
            autoWidth: targetSidebarWidth,
            resizable: sidebarResizable && !iconOnlySidebar,
            minWidth: sidebarResizableMinWidth,
            maxWidth: sidebarResizableMaxWidth,
            duration: AppMotionTokens.navigationSidebar.durationFor(
              reverse: iconOnlySidebar,
              reduceMotion: reduceMotion,
            ),
            curve: AppMotionTokens.navigationSidebar.curve,
            initialWidth: initialSidebarWidth,
            onWidthChanged: onSidebarWidthChanged,
            content: content,
            sidebarBuilder: (context, width) => LayoutBuilder(
              builder: (context, constraints) {
                final currentWidth = constraints.maxWidth;
                final compact =
                    currentWidth <
                    (sidebarCompactWidth + sidebarIconOnlyWidth) / 2;
                return _NavigationSidebar(
                  destinations: destinations,
                  selectedIndex: index,
                  onSelected: _select,
                  title: appTitle,
                  appIcon: appIcon,
                  showTitle: showTitle && !compact,
                  quickActions: quickActions,
                  compact: compact,
                  width: currentWidth,
                  surface: surface,
                  selectionSurface: selectionSurface,
                  selectionForeground: selectionForeground,
                );
              },
            ),
          )
        : content;

    // The window-level fill must not sit on top of the native material. When
    // the platform material is live, this fill would paint a surface across the
    // whole window and hide it -- the material is already the bottom-most
    // visible layer, so the fill has to stand down.
    //
    // The decision comes from [AppAcrylicMaterial], not from the surface token's
    // alpha. Alpha only records what the theme would like to do; the scope
    // records whether the platform material is actually armed, and a fill that
    // stands down without an armed material leaves a bare hole in the window.
    final windowFill = AppAcrylicMaterial.windowFill(context, scheme.surface);

    return Scaffold(
      backgroundColor: windowFill,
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

/// Desktop navigation shell that lets the sidebar width be dragged.
///
/// The sidebar keeps the package motion token while the breakpoints change, and
/// hands the width to [AppVerticalSplitRatioHandle] once the user drags. The
/// handle is overlaid on the sidebar edge instead of reserving layout space, so
/// the page content keeps the exact geometry it had before the drag band was
/// added and the idle bar stays an invitation rather than a layout shift.
class _ResizableNavigationSidebar extends StatefulWidget {
  const _ResizableNavigationSidebar({
    required this.autoWidth,
    required this.resizable,
    required this.minWidth,
    required this.maxWidth,
    required this.duration,
    required this.curve,
    required this.initialWidth,
    required this.onWidthChanged,
    required this.content,
    required this.sidebarBuilder,
  });

  final double autoWidth;
  final bool resizable;
  final double minWidth;
  final double maxWidth;
  final Duration duration;
  final Curve curve;
  final double? initialWidth;
  final ValueChanged<double>? onWidthChanged;
  final Widget content;
  final Widget Function(BuildContext context, double width) sidebarBuilder;

  @override
  State<_ResizableNavigationSidebar> createState() =>
      _ResizableNavigationSidebarState();
}

class _ResizableNavigationSidebarState
    extends State<_ResizableNavigationSidebar> {
  /// Width the user dragged to, or null while the layout still decides.
  double? _width;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _width = widget.initialWidth;
  }

  @override
  void didUpdateWidget(covariant _ResizableNavigationSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialWidth != widget.initialWidth) {
      _width = widget.initialWidth;
    }
  }

  double _maxAllowed(double available) {
    // The content column always keeps a usable working area, so a drag can
    // never squeeze the page out of the window on a narrow desktop shell.
    final contentFloor = available - 360;
    final ceiling = contentFloor < widget.minWidth
        ? widget.minWidth
        : contentFloor;
    return widget.maxWidth.clamp(widget.minWidth, ceiling).toDouble();
  }

  double _resolveWidth(double available) {
    if (!widget.resizable) return widget.autoWidth;
    final requested = _width ?? widget.autoWidth;
    return requested.clamp(widget.minWidth, _maxAllowed(available)).toDouble();
  }

  void _onRatioChanged(double ratio, double available) {
    final maxAllowed = _maxAllowed(available);
    final width = (ratio * available)
        .clamp(widget.minWidth, maxAllowed)
        .toDouble();
    setState(() {
      _dragging = true;
      _width = width;
    });
    widget.onWidthChanged?.call(width);
  }

  void _onChangeEnd() {
    if (!_dragging) return;
    setState(() => _dragging = false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final width = _resolveWidth(available);
        final maxAllowed = _maxAllowed(available);
        final showHandle = widget.resizable && maxAllowed - widget.minWidth > 1;
        final ratio = available <= 0 ? 0.0 : (width / available);
        final minRatio = available <= 0 ? 0.0 : widget.minWidth / available;
        final maxRatio = available <= 0 ? 1.0 : maxAllowed / available;
        final resetRatio = available <= 0
            ? 0.0
            : (widget.autoWidth / available)
                  .clamp(widget.minWidth / available, maxRatio)
                  .toDouble();

        return Stack(
          fit: StackFit.expand,
          children: [
            Row(
              children: [
                AnimatedContainer(
                  key: const ValueKey('app-navigation-sidebar-width-animation'),
                  duration: _dragging ? Duration.zero : widget.duration,
                  curve: widget.curve,
                  width: width,
                  child: ClipRect(child: widget.sidebarBuilder(context, width)),
                ),
                Expanded(child: widget.content),
              ],
            ),
            if (showHandle)
              Positioned(
                left: width - appVerticalSplitRatioHandleHitWidth / 2,
                top: 0,
                bottom: 0,
                width: appVerticalSplitRatioHandleHitWidth,
                child: AppVerticalSplitRatioHandle(
                  key: const ValueKey('app-navigation-sidebar-ratio-handle'),
                  ratio: ratio,
                  availableExtent: available,
                  minRatio: minRatio,
                  maxRatio: maxRatio,
                  resetRatio: resetRatio,
                  semanticsLabel: '调整导航栏宽度',
                  onRatioChanged: (value) => _onRatioChanged(value, available),
                  onChangeEnd: _onChangeEnd,
                ),
              ),
          ],
        );
      },
    );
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
  final Color selectionSurface;
  final Color selectionForeground;

  @override
  Widget build(BuildContext context) {
    // The window caption strip belongs to the window root alone. `0` keeps the
    // sidebar flush with the top edge on every surface that has no caption
    // inset; on Windows the injected inset is the title bar height, so the
    // navigation tier starts below the title bar. Without this the navigation
    // fill painted the left half of the caption strip while the right half
    // showed the root fill, and the title bar read as a second surface level
    // instead of the one window background.
    final captionInset = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.only(top: captionInset),
      child: Material(
        key: const ValueKey('app-adaptive-navigation-sidebar'),
        color: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(AppAdaptiveNavigationBar.sidebarRadius),
            bottomRight: Radius.circular(
              AppAdaptiveNavigationBar.sidebarRadius,
            ),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: ColoredBox(
          key: const ValueKey('app-navigation-acrylic-tint'),
          color: surface,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: SafeArea(
              top: false,
              right: false,
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppAdaptiveNavigationBar.sidebarHorizontalInset,
                  AppAdaptiveNavigationBar.sidebarVerticalInset,
                  AppAdaptiveNavigationBar.sidebarHorizontalInset,
                  AppAdaptiveNavigationBar.sidebarVerticalInset + 2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SidebarHeader(
                      title: title,
                      appIcon: appIcon,
                      showTitle: showTitle,
                    ),
                    if (quickActions.isNotEmpty) ...[
                      const SizedBox(
                        height: AppAdaptiveNavigationBar.sidebarBlockGap,
                      ),
                      for (final action in quickActions) ...[
                        _QuickActionCapsule(
                          action: action,
                          selectionSurface: selectionSurface,
                          selectionForeground: selectionForeground,
                          compact: compact,
                        ),
                        const SizedBox(
                          height: AppAdaptiveNavigationBar.sidebarCapsuleGap,
                        ),
                      ],
                    ],
                    const SizedBox(
                      height: AppAdaptiveNavigationBar.sidebarBlockGap,
                    ),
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
      size: AppAdaptiveNavigationBar.sidebarHeaderIconSize,
      color: scheme.primary,
    );
    return Semantics(
      header: true,
      label: title,
      child: SizedBox(
        key: const ValueKey('app-navigation-sidebar-header'),
        height: AppAdaptiveNavigationBar.sidebarHeaderHeight,
        child: showTitle
            ? Row(
                children: [
                  icon,
                  const SizedBox(width: 8),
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
                  ? const EdgeInsets.all(8)
                  : const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: compact
                  ? Center(
                      child: Icon(
                        action.icon,
                        size: AppAdaptiveNavigationBar.quickActionIconSize,
                        color: selectionForeground,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          action.icon,
                          size: AppAdaptiveNavigationBar.quickActionIconSize,
                          color: selectionForeground,
                        ),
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
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: DecoratedBox(
              key: const ValueKey('app-navigation-selection-surface'),
              decoration: BoxDecoration(
                color: selectionSurface,
                borderRadius: BorderRadius.circular(
                  AppAdaptiveNavigationBar.navigationItemRadius,
                ),
                border: Border.all(
                  color: selectionForeground.withValues(alpha: .24),
                ),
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
    return NavigationBar(
      key: const ValueKey('app-adaptive-navigation-bottom-bar'),
      height: AppAdaptiveNavigationBar.bottomBarHeight,
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      backgroundColor: surface,
      indicatorColor: selectionSurface,
      surfaceTintColor: Colors.transparent,
      destinations: [
        for (final destination in destinations)
          NavigationDestination(
            icon: Icon(destination.icon),
            selectedIcon: Icon(destination.selectedIcon),
            label: destination.label,
          ),
      ],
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
    this.height,
  });

  final int selectedIndex;
  final Offset offset;
  final Widget child;
  final double? left;
  final double? top;
  final double? right;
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
      builder: (context, value, _) => Icon(
        icon,
        size: AppAdaptiveNavigationBar.navigationIconSize,
        color: value,
      ),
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
          overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
            if (states.contains(WidgetState.pressed)) {
              return selectedForeground.withValues(
                alpha: AppAdaptiveNavigationBar.navigationPressedOpacity,
              );
            }
            if (states.contains(WidgetState.hovered)) {
              return selectedForeground.withValues(
                alpha: AppAdaptiveNavigationBar.navigationHoverOpacity,
              );
            }
            if (states.contains(WidgetState.focused)) {
              return selectedForeground.withValues(
                alpha: AppAdaptiveNavigationBar.navigationFocusOpacity,
              );
            }
            return null;
          }),
          borderRadius: BorderRadius.circular(
            AppAdaptiveNavigationBar.navigationItemRadius,
          ),
          child: Padding(
            padding: horizontal && !iconOnly
                ? const EdgeInsets.symmetric(horizontal: 10)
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
                      const SizedBox(width: 10),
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

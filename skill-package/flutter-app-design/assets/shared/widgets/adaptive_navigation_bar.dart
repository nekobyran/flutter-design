import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart'
    show
        GestureBinding,
        PointerDownEvent,
        PointerScrollEvent,
        PointerSignalEvent,
        VerticalDragGestureRecognizer;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart' show SpringSimulation;

import '../../motion/app_motion.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_ui_tokens.dart';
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
  static const sidebarCompactWidth = AppUiTokens.desktopSidebarCompactWidth;

  /// Desktop sidebar width when destinations show their labels.
  static const sidebarExpandedWidth = AppUiTokens.desktopSidebarExpandedWidth;

  /// Desktop sidebar width when only icons fit.
  static const sidebarIconOnlyWidth = AppUiTokens.desktopSidebarIconOnlyWidth;

  /// Drag band for the desktop navigation sidebar.
  ///
  /// The desktop range is 160–480dp; the layout also reserves at least 360dp
  /// for the page content on narrow windows.
  static const sidebarResizableMinWidth = AppUiTokens.desktopSidebarMinWidth;
  static const sidebarResizableMaxWidth = AppUiTokens.desktopSidebarMaxWidth;

  static const sidebarWideBreakpoint = AppUiTokens.desktopWideBreakpoint;
  static const sidebarRadius = AppUiTokens.desktopSurfaceRadius;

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

  /// Mobile landscape uses a vertical rail of the destinations that the
  /// portrait bottom bar already owns.
  ///
  /// Desktop platforms, and desktop Web user agents, keep the desktop sidebar
  /// regardless of orientation. Native mobile platforms and mobile Web user
  /// agents never inherit desktop navigation merely because the viewport is
  /// landscape.
  static bool usesMobileRail({
    required bool isWeb,
    required TargetPlatform platform,
    required Orientation orientation,
    String? webUserAgent,
  }) {
    return !usesDesktopNavigation(
          isWeb: isWeb,
          platform: platform,
          webUserAgent: webUserAgent,
        ) &&
        orientation == Orientation.landscape;
  }

  /// Minimum height of one desktop destination row.
  static const navigationItemHeight = AppUiTokens.desktopCompactRowMinHeight;

  static const bottomBarHeight = 72.0;

  /// Width reserved for the vertically centered mobile landscape rail.
  static const mobileRailWidth = 80.0;

  /// Horizontal inset of the sidebar content from its own edges.
  static const sidebarHorizontalInset = 10.0;

  /// Vertical inset of the sidebar content from its own edges.
  static const sidebarVerticalInset = 10.0;

  /// Gap between the sidebar header and the first block below it.
  static const sidebarBlockGap = 8.0;

  /// Gap between stacked quick-action capsules.
  static const sidebarCapsuleGap = 6.0;

  /// Height of the sidebar header row (app icon plus title).
  static const sidebarHeaderHeight = AppUiTokens.desktopHeaderLeadingSize;

  /// Size of the app icon painted in the sidebar header.
  static const sidebarHeaderIconSize = 22.0;

  /// Icon size inside a destination row.
  static const navigationIconSize = 18.0;

  /// Icon size inside a quick-action capsule.
  static const quickActionIconSize = 18.0;

  /// Corner radius of a destination row.
  static const navigationItemRadius = AppUiTokens.desktopSurfaceRadius;

  /// Desktop sidebar interaction state-layer opacities.
  static const navigationHoverOpacity = .14;
  static const navigationFocusOpacity = .14;
  static const navigationPressedOpacity = .18;

  /// Desktop navigation indicator direct-manipulation values.
  static const navigationIndicatorDragScale = 1.08;
  static const navigationIndicatorScaleDuration = Duration(milliseconds: 80);
  static const navigationWheelStep = 24.0;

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
    final mobileRail = usesMobileRail(
      isWeb: kIsWeb,
      platform: theme.platform,
      orientation: media.orientation,
    );
    final sidebar = desktopNavigation || mobileRail;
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
    final surface = AppAcrylicMaterial.navigationFill(
      context,
      surfaceColor ??
          hierarchy?.navigationSurface ??
          scheme.surfaceContainerLow,
    );
    final outline =
        outlineColor ?? hierarchy?.navigationOutline ?? scheme.outlineVariant;
    final selectionForeground =
        hierarchy?.navigationSelectionForeground ??
        (desktopNavigation ? scheme.primary : scheme.onSecondaryContainer);
    final selectionBase =
        hierarchy?.navigationSelectionSurface ??
        (desktopNavigation
            ? Color.alphaBlend(
                scheme.primary.withValues(
                  alpha: scheme.brightness == Brightness.dark ? .20 : .12,
                ),
                scheme.surface,
              )
            : scheme.secondaryContainer);
    final selectionSurface = desktopNavigation
        ? selectionBase
        : Color.alphaBlend(
            selectionForeground.withValues(
              alpha: scheme.brightness == Brightness.dark ? .14 : .10,
            ),
            selectionBase,
          );

    final targetSidebarWidth = mobileRail
        ? mobileRailWidth
        : iconOnlySidebar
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

    final spec = AppMotionTokens.navigationSidebar;
    final reverse = desktopNavigation ? iconOnlySidebar : !sidebar;

    // One shell builder serves both presentations. Desktop keeps [progress] at 1
    // and lets the rail animate its own breakpoint width; mobile feeds the bar
    // hand-over progress so the reserved bottom space and the rail width move on
    // the same frames while a single page tree stays mounted underneath.
    Widget shell(double progress) => Scaffold(
      backgroundColor: windowFill,
      body: _ResizableNavigationSidebar(
        progress: progress,
        autoWidth: progress > 0 ? targetSidebarWidth : 0,
        resizable:
            desktopNavigation &&
            sidebarResizable &&
            !iconOnlySidebar &&
            progress > 0,
        minWidth: sidebarResizableMinWidth,
        maxWidth: sidebarResizableMaxWidth,
        duration: spec.durationFor(
          reverse: reverse,
          reduceMotion: reduceMotion,
        ),
        curve: spec.curveFor(reverse: reverse),
        initialWidth: initialSidebarWidth,
        onWidthChanged: onSidebarWidthChanged,
        content: content,
        // The rail reads the width it is actually laid out at, so the desktop
        // breakpoint reflow keeps collapsing into the icon-only rail, and the
        // mobile hand-over -- where the clip, not the layout, is animated --
        // still lays the rail out at its full width.
        sidebarBuilder: (context, width) {
          if (!desktopNavigation) {
            if (width <= _navigationRailVisibilityFloor) {
              return const SizedBox.shrink();
            }
            return _MobileNavigationRail(
              destinations: destinations,
              selectedIndex: index,
              onSelected: _select,
              surface: surface,
              selectionSurface: selectionSurface,
              selectionForeground: selectionForeground,
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final layoutWidth = constraints.maxWidth;
              if (layoutWidth <= _navigationRailVisibilityFloor) {
                return const SizedBox.shrink();
              }
              final compact =
                  layoutWidth <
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
                width: layoutWidth,
                surface: surface,
                selectionSurface: selectionSurface,
                selectionForeground: selectionForeground,
                interactive: desktopNavigation,
              );
            },
          );
        },
      ),
      bottomNavigationBar: progress >= 1
          ? null
          : _NavigationHandoverBar(
              progress: progress,
              child: _BottomNavigationBar(
                destinations: destinations,
                selectedIndex: index,
                onSelected: _select,
                surface: surface,
                outline: outline,
                selectionSurface: selectionSurface,
                selectionForeground: selectionForeground,
              ),
            ),
    );

    if (desktopNavigation) return shell(1);
    return _MobileNavigationTransition(
      sidebar: sidebar,
      duration: spec.durationFor(reverse: reverse, reduceMotion: reduceMotion),
      curve: spec.curveFor(reverse: reverse),
      builder: shell,
    );
  }

  void _select(int index) {
    controller?.select(index);
    onDestinationSelected?.call(index);
  }
}

/// Below this width the rail has no room for its own rows, so the shell stops
/// building it. The mobile hand-over relies on this to keep the rail out of the
/// portrait tree entirely.
const double _navigationRailVisibilityFloor = .5;

/// Mobile bar-to-rail hand-over owner.
///
/// The controller lives here rather than in the pages, so the reserved bottom
/// space, the rail width and the bar rotation all read one value and a single
/// page tree stays mounted while the presentation changes.
class _MobileNavigationTransition extends StatefulWidget {
  const _MobileNavigationTransition({
    required this.sidebar,
    required this.duration,
    required this.curve,
    required this.builder,
  });

  /// Whether the rail is the target presentation.
  final bool sidebar;
  final Duration duration;
  final Curve curve;

  /// Builds the shell at [progress], 0 = bottom bar, 1 = sidebar.
  final Widget Function(double progress) builder;

  @override
  State<_MobileNavigationTransition> createState() =>
      _MobileNavigationTransitionState();
}

class _MobileNavigationTransitionState
    extends State<_MobileNavigationTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.sidebar ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant _MobileNavigationTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.sidebar != oldWidget.sidebar) {
      _controller.animateTo(
        widget.sidebar ? 1 : 0,
        duration: widget.duration,
        curve: widget.curve,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(_controller.value),
    );
  }
}

/// The bottom bar half of the mobile hand-over.
///
/// While [progress] runs 0 -> 1 the bar keeps its own layout, gives the rail its
/// reserved bottom space back and swings up around the shared bottom-left corner
/// until it stands where the rail edge is.
class _NavigationHandoverBar extends StatelessWidget {
  const _NavigationHandoverBar({required this.progress, required this.child});

  /// Key of the rotating surface, so hosts and tests can read the mid-frame
  /// angle instead of guessing it from a screenshot.
  static const rotationKey = ValueKey('app-navigation-mobile-rotation');

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final presence = (1 - progress).clamp(0.0, 1.0).toDouble();
    if (presence >= 1) return child;
    final settling = progress > 0;
    return Align(
      heightFactor: presence,
      alignment: Alignment.bottomCenter,
      child: IgnorePointer(
        ignoring: settling,
        child: ExcludeSemantics(
          excluding: settling,
          child: Opacity(
            opacity: presence,
            child: Transform.rotate(
              key: rotationKey,
              angle: -math.pi / 2 * progress,
              alignment: Alignment.bottomLeft,
              child: child,
            ),
          ),
        ),
      ),
    );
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
    required this.progress,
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

  /// Bar-to-rail hand-over progress owned by the mobile shell.
  ///
  /// Desktop navigation keeps this at 1 and lets [duration]/[curve] animate the
  /// breakpoint width. Mobile drives it from the hand-over controller, where the
  /// rail is revealed by the clip instead of being laid out through widths its
  /// rows cannot fit into.
  final double progress;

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
    if (widget.progress <= 0) return 0;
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
        final progress = widget.progress.clamp(0.0, 1.0).toDouble();
        final resolvedWidth = _resolveWidth(available);
        final width = resolvedWidth * progress;
        final revealing = progress > 0 && progress < 1;
        final maxAllowed = _maxAllowed(available);
        final showHandle =
            widget.resizable &&
            progress >= 1 &&
            maxAllowed - widget.minWidth > 1;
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
                  duration: _dragging || progress < 1
                      ? Duration.zero
                      : widget.duration,
                  curve: widget.curve,
                  width: width,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      // While the hand-over reveals the rail the clip owns the
                      // motion, so the rail keeps its own layout width instead
                      // of passing through widths its rows cannot fit into.
                      minWidth: revealing ? resolvedWidth : null,
                      maxWidth: revealing ? resolvedWidth : null,
                      child: widget.sidebarBuilder(context, width),
                    ),
                  ),
                ),
                Expanded(child: widget.content),
              ],
            ),
            if (showHandle)
              Positioned(
                left: width - appNavigationRatioHandleHitWidth / 2,
                top: 0,
                bottom: 0,
                width: appNavigationRatioHandleHitWidth,
                child: AppVerticalSplitRatioHandle(
                  key: const ValueKey('app-navigation-sidebar-ratio-handle'),
                  style: AppSplitRatioHandleStyle.navigation,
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
    required this.interactive,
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
  final bool interactive;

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
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: SafeArea(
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
                      interactive: interactive,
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
      child: ConstrainedBox(
        key: const ValueKey('app-navigation-sidebar-header'),
        constraints: const BoxConstraints(
          minHeight: AppAdaptiveNavigationBar.sidebarHeaderHeight,
        ),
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
                        fontWeight: AppUiTokens.usesDesktopLayout(context)
                            ? FontWeight.w600
                            : FontWeight.w700,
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

class _SidebarDestinations extends StatefulWidget {
  const _SidebarDestinations({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.selectionSurface,
    required this.selectionForeground,
    required this.iconOnly,
    required this.interactive,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color selectionSurface;
  final Color selectionForeground;
  final bool iconOnly;
  final bool interactive;

  @override
  State<_SidebarDestinations> createState() => _SidebarDestinationsState();
}

class _IndicatorVerticalDragRecognizer extends VerticalDragGestureRecognizer {
  _IndicatorVerticalDragRecognizer({
    required this.containsIndicator,
    super.debugOwner,
  });

  bool Function(double) containsIndicator;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (!containsIndicator(event.localPosition.dy)) return;
    super.addAllowedPointer(event);
  }
}

class _SidebarDestinationsState extends State<_SidebarDestinations>
    with SingleTickerProviderStateMixin {
  late final AnimationController _positionController;
  late final ScrollController _scrollController;
  double _position = 0;
  double _dragStartPosition = 0;
  double _dragDistance = 0;
  double _scrollAccumulator = 0;
  Duration? _lastScrollTimestamp;
  int _dragTargetIndex = 0;
  bool _dragging = false;
  bool _dragEligible = false;
  bool _indicatorPressed = false;
  double _itemHeight = AppAdaptiveNavigationBar.navigationItemHeight;
  List<String> _measuredLabels = const [];
  bool? _measuredIconOnly;
  bool _revealScheduled = false;

  double get _maxPosition => (widget.destinations.length - 1) * _itemHeight;

  double _targetFor(int index) => index * _itemHeight;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _position = _targetFor(
      widget.selectedIndex,
    ).clamp(0.0, _maxPosition).toDouble();
    _positionController = AnimationController.unbounded(
      vsync: this,
      value: _position,
    )..addListener(_handlePositionChanged);
    _scheduleSelectedReveal();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateItemHeight();
  }

  void _updateItemHeight() {
    _measuredLabels = [for (final item in widget.destinations) item.label];
    _measuredIconOnly = widget.iconOnly;
    final desktop = AppUiTokens.usesDesktopLayout(context);
    var height = desktop ? AppAdaptiveNavigationBar.navigationItemHeight : 36.0;
    if (!widget.iconOnly) {
      final style = Theme.of(context).textTheme.labelLarge!.copyWith(
        fontWeight: desktop ? FontWeight.w600 : FontWeight.w700,
      );
      for (final destination in widget.destinations) {
        final painter = TextPainter(
          text: TextSpan(text: destination.label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
          maxLines: 1,
        )..layout();
        // Keep the normal desktop rhythm; enlarged text retains vertical inset
        // and grows the row instead of clipping the label.
        height = math.max(
          height,
          painter.height +
              (desktop ? AppDesktopDensity.navigationTextInset : 12),
        );
        painter.dispose();
      }
    }
    if (_itemHeight == height) return;
    _positionController.stop();
    _itemHeight = height;
    _dragging = false;
    _dragEligible = false;
    _indicatorPressed = false;
    _positionController.value = _targetFor(widget.selectedIndex);
    _scheduleSelectedReveal();
  }

  bool _labelsChanged() {
    if (_measuredLabels.length != widget.destinations.length) return true;
    for (var index = 0; index < widget.destinations.length; index++) {
      if (_measuredLabels[index] != widget.destinations[index].label) {
        return true;
      }
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant _SidebarDestinations oldWidget) {
    super.didUpdateWidget(oldWidget);
    final labelsChanged = _labelsChanged();
    if (labelsChanged || _measuredIconOnly != widget.iconOnly) {
      _updateItemHeight();
    }
    if (oldWidget.destinations.length != widget.destinations.length) {
      _position = _position.clamp(0.0, _maxPosition);
      _positionController.value = _position;
    }
    if (widget.selectedIndex != oldWidget.selectedIndex || labelsChanged) {
      _scheduleSelectedReveal();
    }
    if (!oldWidget.interactive && widget.interactive) {
      _position = _targetFor(
        widget.selectedIndex,
      ).clamp(0.0, _maxPosition).toDouble();
      _positionController.value = _position;
      return;
    }
    if (!widget.interactive || _dragging) return;
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _animateToIndex(widget.selectedIndex, velocity: 0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _positionController
      ..removeListener(_handlePositionChanged)
      ..dispose();
    super.dispose();
  }

  void _scheduleSelectedReveal() {
    if (_revealScheduled) return;
    _revealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealScheduled = false;
      if (!mounted || _dragging || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!position.hasViewportDimension) return;

      final rowTop = _targetFor(widget.selectedIndex);
      final rowBottom = rowTop + _itemHeight;
      final visibleTop = position.pixels;
      final visibleBottom = visibleTop + position.viewportDimension;
      final double target;
      if (rowTop < visibleTop || _itemHeight >= position.viewportDimension) {
        target = rowTop;
      } else if (rowBottom > visibleBottom) {
        target = rowBottom - position.viewportDimension;
      } else {
        return;
      }
      final offset = target
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if ((offset - visibleTop).abs() < .5) return;

      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(offset);
      } else {
        final spec = AppMotionTokens.navigationContent;
        _scrollController.animateTo(
          offset,
          duration: spec.durationFor(reverse: false, reduceMotion: false),
          curve: spec.curve,
        );
      }
    });
  }

  void _handlePositionChanged() {
    final next = _positionController.value.clamp(0.0, _maxPosition);
    if (!mounted || (next - _position).abs() < .001) return;
    setState(() => _position = next);
  }

  void _animateToIndex(int index, {required double velocity}) {
    final target = _targetFor(index).clamp(0.0, _maxPosition).toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _positionController.stop();
      _positionController.value = target;
      _handlePositionChanged();
      return;
    }
    final boundedVelocity = velocity.clamp(-2400.0, 2400.0) * .35;
    _positionController.animateWith(
      SpringSimulation(
        AppMotionTokens.criticalSpring,
        _position,
        target,
        boundedVelocity,
      ),
    );
  }

  bool _indicatorContains(double y) {
    const slop = 6.0;
    return y >= _position - slop && y <= _position + _itemHeight + slop;
  }

  int _indexForPosition(double position) {
    if (widget.destinations.length <= 1) return 0;
    return (position / _itemHeight)
        .round()
        .clamp(0, widget.destinations.length - 1)
        .toInt();
  }

  void _setIndicatorPressed(bool pressed) {
    if (_indicatorPressed == pressed || !mounted) return;
    setState(() => _indicatorPressed = pressed);
  }

  void _handlePanDown(DragDownDetails details) {
    _setIndicatorPressed(
      widget.interactive && _indicatorContains(details.localPosition.dy),
    );
  }

  void _handlePanStart(DragStartDetails details) {
    if (!_indicatorPressed) {
      return;
    }
    _positionController.stop();
    _dragEligible = true;
    _dragging = true;
    _dragStartPosition = _position;
    _dragDistance = 0;
    _dragTargetIndex = widget.selectedIndex;
    setState(() {});
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (!_dragEligible) return;
    _dragDistance += details.delta.dy;
    final next = (_dragStartPosition + _dragDistance)
        .clamp(0.0, _maxPosition)
        .toDouble();
    _positionController.value = next;
    final index = _indexForPosition(next);
    if (index == _dragTargetIndex) return;
    _dragTargetIndex = index;
    widget.onSelected(index);
  }

  void _handlePanEnd(DragEndDetails details) {
    if (!_dragEligible) return;
    final index = _indexForPosition(_position);
    _dragTargetIndex = index;
    widget.onSelected(index);
    _dragging = false;
    _dragEligible = false;
    _indicatorPressed = false;
    setState(() {});
    _animateToIndex(index, velocity: details.velocity.pixelsPerSecond.dy);
    _scheduleSelectedReveal();
  }

  void _handlePanCancel() {
    _setIndicatorPressed(false);
    if (!_dragEligible) return;
    _handlePanEnd(DragEndDetails());
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (!widget.interactive || _dragging || event is! PointerScrollEvent) {
      return;
    }
    if (event.scrollDelta.dy == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      _handleResolvedPointerSignal,
    );
  }

  void _handleResolvedPointerSignal(PointerSignalEvent event) {
    final delta = (event as PointerScrollEvent).scrollDelta.dy;
    final timestamp = event.timeStamp;
    if (_lastScrollTimestamp == null ||
        timestamp - _lastScrollTimestamp! > const Duration(milliseconds: 220)) {
      _scrollAccumulator = 0;
    }
    _lastScrollTimestamp = timestamp;
    _scrollAccumulator += delta;
    if (_scrollAccumulator.abs() <
        AppAdaptiveNavigationBar.navigationWheelStep) {
      return;
    }

    final direction = _scrollAccumulator.isNegative ? -1 : 1;
    _scrollAccumulator = 0;
    final next = (widget.selectedIndex + direction)
        .clamp(0, widget.destinations.length - 1)
        .toInt();
    if (next != widget.selectedIndex) {
      widget.onSelected(next);
    }
  }

  Widget _selectionSurface() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: DecoratedBox(
        key: const ValueKey('app-navigation-selection-surface'),
        decoration: BoxDecoration(
          color: widget.selectionSurface,
          border: widget.interactive
              ? null
              : Border.all(
                  color: widget.selectionForeground.withValues(alpha: .24),
                ),
          borderRadius: BorderRadius.circular(
            AppAdaptiveNavigationBar.navigationItemRadius,
          ),
        ),
      ),
    );
  }

  Widget _destinationColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < widget.destinations.length; index++)
          _NavigationButton(
            destination: widget.destinations[index],
            selected: index == widget.selectedIndex,
            horizontal: true,
            iconOnly: widget.iconOnly,
            selectedForeground: widget.selectionForeground,
            itemHeight: _itemHeight,
            onPressed: () => widget.onSelected(index),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final stack = Stack(
      key: const ValueKey('app-navigation-sidebar-destinations'),
      children: [
        if (widget.interactive)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: _itemHeight,
            child: Transform.translate(
              key: const ValueKey('app-navigation-indicator-transform'),
              offset: Offset(0, _position),
              child: _SidebarNavigationIndicatorScale(
                active: _dragging || _indicatorPressed,
                child: RepaintBoundary(child: _selectionSurface()),
              ),
            ),
          )
        else
          _AnimatedNavigationIndicator(
            selectedIndex: widget.selectedIndex,
            offset: Offset(0, _targetFor(widget.selectedIndex)),
            left: 0,
            right: 0,
            top: 0,
            height: _itemHeight,
            child: _selectionSurface(),
          ),
        _destinationColumn(),
      ],
    );

    if (!widget.interactive) {
      return SingleChildScrollView(controller: _scrollController, child: stack);
    }
    return SingleChildScrollView(
      controller: _scrollController,
      child: Listener(
        key: const ValueKey('app-navigation-wheel-listener'),
        behavior: HitTestBehavior.opaque,
        onPointerSignal: _handlePointerSignal,
        child: RawGestureDetector(
          key: const ValueKey('app-navigation-indicator-drag-region'),
          behavior: HitTestBehavior.translucent,
          gestures: {
            _IndicatorVerticalDragRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  _IndicatorVerticalDragRecognizer
                >(
                  () => _IndicatorVerticalDragRecognizer(
                    containsIndicator: _indicatorContains,
                    debugOwner: this,
                  ),
                  (recognizer) => recognizer
                    ..containsIndicator = _indicatorContains
                    ..onDown = _handlePanDown
                    ..onStart = _handlePanStart
                    ..onUpdate = _handlePanUpdate
                    ..onEnd = _handlePanEnd
                    ..onCancel = _handlePanCancel,
                ),
          },
          child: stack,
        ),
      ),
    );
  }
}

class _SidebarNavigationIndicatorScale extends StatelessWidget {
  const _SidebarNavigationIndicatorScale({
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: const ValueKey('app-navigation-indicator-scale'),
      tween: Tween<double>(
        end: active ? AppAdaptiveNavigationBar.navigationIndicatorDragScale : 1,
      ),
      duration: reduceMotion
          ? Duration.zero
          : AppAdaptiveNavigationBar.navigationIndicatorScaleDuration,
      curve: Curves.easeOutQuart,
      child: child,
      builder: (context, value, child) => Transform.scale(
        key: const ValueKey('app-navigation-indicator-scale-transform'),
        scale: value,
        child: child,
      ),
    );
  }
}

/// Mobile landscape destination rail.
///
/// It reuses the same [AppDestination] list, selected index and callback as
/// the portrait bottom bar. The destinations stay vertically centered, and the
/// desktop sidebar header, title and quick actions are not part of this form.
class _MobileNavigationRail extends StatelessWidget {
  const _MobileNavigationRail({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.surface,
    required this.selectionSurface,
    required this.selectionForeground,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color surface;
  final Color selectionSurface;
  final Color selectionForeground;

  @override
  Widget build(BuildContext context) {
    // The rail paints its own surface, so the fill extends under the system
    // bars while the destinations stay inside the safe area. Scaffold hands the
    // body its padding untouched (`_BodyBuilder` only adjusts it for
    // extendBody/extendBodyBehindAppBar), and NavigationRail's internal
    // SafeArea only consumes the horizontal edges, so the vertical insets have
    // to be consumed here.
    return Material(
      key: const ValueKey('app-adaptive-navigation-mobile-rail'),
      color: surface,
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            // SliverFillRemaining gives the rail a bounded height so
            // NavigationRail can center its group, and lets it grow and
            // scroll when the destinations no longer fit a short landscape
            // viewport.
            SliverFillRemaining(
              hasScrollBody: false,
              child: NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelected,
                groupAlignment: 0,
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.transparent,
                indicatorColor: selectionSurface,
                // Keep the Material rail's label typography and colors,
                // which are the same labelMedium/onSurface pair the bottom
                // bar resolves, and only re-tint the icon when the hierarchy
                // overrides the foreground.
                selectedIconTheme: IconThemeData(
                  size: 24,
                  color: selectionForeground,
                ),
                destinations: [
                  for (final destination in destinations)
                    NavigationRailDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.selectedIcon),
                      label: Text(
                        destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    required this.itemHeight,
    required this.onPressed,
  });

  final AppDestination destination;
  final bool selected;
  final bool horizontal;
  final bool iconOnly;
  final Color selectedForeground;
  final double itemHeight;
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
    final desktop = AppUiTokens.usesDesktopLayout(context);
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
        height: itemHeight,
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
                                    ? desktop
                                          ? FontWeight.w600
                                          : FontWeight.w700
                                    : desktop
                                    ? FontWeight.w400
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

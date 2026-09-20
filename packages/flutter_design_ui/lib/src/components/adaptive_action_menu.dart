import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/fd_surface_theme.dart';

typedef AppActionMenuButtonBuilder =
    Widget Function(BuildContext context, VoidCallback? showMenu);

/// Responsive geometry for action menus.
///
/// Width is content-driven instead of scaling a 2K screenshot measurement.
/// The viewport only provides an upper bound; text scaling may enlarge the
/// content metrics without making a normal desktop menu grow with the screen.
@immutable
class AppActionMenuMetrics {
  const AppActionMenuMetrics({
    required this.rowHeight,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.menuRadius,
    required this.itemRadius,
    required this.iconSize,
    required this.iconGap,
    required this.shortcutGap,
  });

  final double rowHeight;
  final double horizontalPadding;
  final double verticalPadding;
  final double menuRadius;
  final double itemRadius;
  final double iconSize;
  final double iconGap;
  final double shortcutGap;

  static const double screenEdgeInset = 8;
  static const Offset submenuFlushOffset = Offset.zero;

  static AppActionMenuMetrics resolve(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final accessibilityScale = math.sqrt(textScale.clamp(1.0, 2.0));
    final scale = accessibilityScale.clamp(1.0, 1.25).toDouble();

    return AppActionMenuMetrics(
      rowHeight: (36 * scale).clamp(36, 48).toDouble(),
      horizontalPadding: (28 * scale).clamp(24, 32).toDouble(),
      verticalPadding: (8 * scale).clamp(6, 10).toDouble(),
      menuRadius: (14 * scale).clamp(12, 18).toDouble(),
      itemRadius: (12 * scale).clamp(10, 16).toDouble(),
      iconSize: (18 * scale).clamp(17, 20).toDouble(),
      iconGap: (20 * scale).clamp(16, 24).toDouble(),
      shortcutGap: (16 * scale).clamp(12, 20).toDouble(),
    );
  }

  double widthFor(
    BuildContext context,
    List<AppActionMenuEntry> entries, {
    bool wide = false,
  }) {
    final availableWidth = math.max(0.0, MediaQuery.sizeOf(context).width - 16);
    final maximumWidth = math.min(availableWidth, wide ? 420.0 : 360.0);
    if (maximumWidth <= 0) return 0;

    final textStyle =
        Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w400) ??
        const TextStyle(fontSize: 14);
    var widest = 0.0;
    for (final entry in entries) {
      switch (entry) {
        case AppActionMenuDivider():
          continue;
        case AppActionMenuItem():
          var width =
              horizontalPadding * 2 +
              iconSize +
              iconGap +
              _textWidth(context, entry.label, textStyle);
          if (entry.shortcut case final shortcut?) {
            width += shortcutGap + _textWidth(context, shortcut, textStyle);
          }
          widest = math.max(widest, width);
        case AppActionSubmenu():
          final width =
              horizontalPadding * 2 +
              iconSize +
              iconGap +
              _textWidth(context, entry.label, textStyle) +
              24;
          widest = math.max(widest, width);
      }
    }

    final minimumWidth = math.min(176.0, maximumWidth);
    return widest.clamp(minimumWidth, maximumWidth).toDouble();
  }

  double _textWidth(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }
}

/// Exposes whether an app action menu currently owns the top interaction layer.
abstract final class AppMenuLayer {
  static final Map<Object, List<VoidCallback>> _closeCallbacksByView =
      <Object, List<VoidCallback>>{};

  static bool get isOpen =>
      _closeCallbacksByView.values.any((callbacks) => callbacks.isNotEmpty);

  static bool isOpenFor(BuildContext context) =>
      _closeCallbacksByView[View.of(context)]?.isNotEmpty ?? false;

  /// Legacy single-view fallback. Multi-view shells should use [closeTopFor].
  static bool closeTop() {
    for (final callbacks in _closeCallbacksByView.values.toList().reversed) {
      if (callbacks.isEmpty) continue;
      callbacks.last();
      return true;
    }
    return false;
  }

  static bool closeTopFor(BuildContext context) =>
      _closeTopForView(View.of(context));

  static bool _closeTopForView(Object view) {
    final callbacks = _closeCallbacksByView[view];
    if (callbacks == null || callbacks.isEmpty) return false;
    callbacks.last();
    return true;
  }

  static void _opened(Object view, VoidCallback close) {
    (_closeCallbacksByView[view] ??= <VoidCallback>[]).add(close);
  }

  static void _closed(Object view, VoidCallback close) {
    final callbacks = _closeCallbacksByView[view];
    if (callbacks == null) return;
    callbacks.remove(close);
    if (callbacks.isEmpty) _closeCallbacksByView.remove(view);
  }
}

@immutable
sealed class AppActionMenuEntry {
  const AppActionMenuEntry();
}

@immutable
final class AppActionMenuItem extends AppActionMenuEntry {
  const AppActionMenuItem({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.itemKey,
    this.shortcut,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? itemKey;
  final String? shortcut;
  final bool destructive;
}

@immutable
final class AppActionSubmenu extends AppActionMenuEntry {
  const AppActionSubmenu({
    required this.label,
    required this.icon,
    required this.entries,
    this.itemKey,
    this.wide = false,
  });

  final String label;
  final IconData icon;
  final List<AppActionMenuEntry> entries;
  final Key? itemKey;
  final bool wide;
}

@immutable
final class AppActionMenuDivider extends AppActionMenuEntry {
  const AppActionMenuDivider();
}

/// One Material action menu is shared by mouse, touch and keyboard input.
class AppAdaptiveActionMenu extends StatefulWidget {
  const AppAdaptiveActionMenu({
    super.key,
    required this.entries,
    required this.builder,
    this.semanticLabel,
    this.enabled = true,
    this.platform,
  });

  final List<AppActionMenuEntry> entries;
  final AppActionMenuButtonBuilder builder;
  final String? semanticLabel;
  final bool enabled;
  final TargetPlatform? platform;

  @override
  State<AppAdaptiveActionMenu> createState() => _AppAdaptiveActionMenuState();
}

class _AppAdaptiveActionMenuState extends State<AppAdaptiveActionMenu> {
  bool _registeredOpen = false;
  MenuController? _menuController;
  Object? _menuView;
  late final VoidCallback _closeCallback = _closeRootMenu;

  void _closeRootMenu() => _menuController?.close();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextView = View.of(context);
    final previousView = _menuView;
    if (identical(previousView, nextView)) return;
    if (_registeredOpen && previousView != null) {
      AppMenuLayer._closed(previousView, _closeCallback);
    }
    _menuView = nextView;
    if (_registeredOpen) {
      AppMenuLayer._opened(nextView, _closeCallback);
    }
  }

  void _handleOpen() {
    if (_registeredOpen) return;
    _registeredOpen = true;
    final view = _menuView ?? View.of(context);
    _menuView = view;
    AppMenuLayer._opened(view, _closeCallback);
  }

  void _handleClose() {
    if (!_registeredOpen) return;
    _registeredOpen = false;
    final view = _menuView;
    if (view != null) AppMenuLayer._closed(view, _closeCallback);
  }

  @override
  void dispose() {
    _handleClose();
    super.dispose();
  }

  bool _isDesktop(BuildContext context) {
    final resolved = widget.platform ?? Theme.of(context).platform;
    return switch (resolved) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux => true,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final metrics = AppActionMenuMetrics.resolve(context);
    final menuWidth = metrics.widthFor(context, widget.entries);
    final desktop = _isDesktop(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return MenuAnchor(
      consumeOutsideTap: true,
      clipBehavior: Clip.antiAlias,
      animated: !reduceMotion,
      onOpen: _handleOpen,
      onClose: _handleClose,
      style: _menuStyle(context, menuWidth, metrics),
      alignmentOffset: const Offset(0, 8),
      menuChildren: _buildEntries(context, widget.entries, menuWidth, metrics),
      builder: (context, controller, child) {
        _menuController = controller;
        void toggle({Offset? position}) {
          if (!widget.enabled) return;
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open(position: position);
          }
        }

        final trigger = widget.builder(context, widget.enabled ? toggle : null);
        return Semantics(
          label: widget.semanticLabel,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onSecondaryTapDown: desktop
                ? (details) => toggle(position: details.localPosition)
                : null,
            onLongPressStart: desktop
                ? null
                : (details) => toggle(position: details.localPosition),
            child: trigger,
          ),
        );
      },
    );
  }

  MenuStyle _menuStyle(
    BuildContext context,
    double width,
    AppActionMenuMetrics metrics,
  ) {
    final colors = Theme.of(context).colorScheme;
    final surfaces = FdSurfaceTheme.of(context);
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(surfaces.containerHigh),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: WidgetStatePropertyAll(
        colors.shadow.withValues(alpha: 0.28),
      ),
      elevation: const WidgetStatePropertyAll(8),
      side: WidgetStatePropertyAll(
        BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.22),
          width: 0,
        ),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: metrics.verticalPadding),
      ),
      minimumSize: WidgetStatePropertyAll(Size(width, 0)),
      maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(metrics.menuRadius)),
        ),
      ),
    );
  }

  List<Widget> _buildEntries(
    BuildContext context,
    List<AppActionMenuEntry> entries,
    double menuWidth,
    AppActionMenuMetrics metrics,
  ) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return [
      for (final entry in entries)
        switch (entry) {
          AppActionMenuDivider() => Padding(
            padding: EdgeInsets.symmetric(vertical: metrics.verticalPadding),
            child: Divider(
              height: 1,
              thickness: 0,
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          AppActionMenuItem() => _buildItem(context, entry, menuWidth, metrics),
          AppActionSubmenu() => _buildSubmenu(
            context,
            entry,
            menuWidth,
            metrics,
            reduceMotion: reduceMotion,
          ),
        },
    ];
  }

  Widget _buildSubmenu(
    BuildContext context,
    AppActionSubmenu entry,
    double parentMenuWidth,
    AppActionMenuMetrics metrics, {
    required bool reduceMotion,
  }) {
    final submenuWidth = metrics.widthFor(
      context,
      entry.entries,
      wide: entry.wide,
    );
    return SubmenuButton(
      key: entry.itemKey,
      animated: !reduceMotion,
      clipBehavior: Clip.antiAlias,
      alignmentOffset: AppActionMenuMetrics.submenuFlushOffset,
      style: _itemStyle(context, metrics),
      menuStyle: _menuStyle(context, submenuWidth, metrics),
      submenuIcon: WidgetStatePropertyAll(
        Icon(Icons.chevron_right_rounded, size: metrics.iconSize),
      ),
      menuChildren: _buildEntries(
        context,
        entry.entries,
        submenuWidth,
        metrics,
      ),
      child: _itemContent(
        context,
        width: math.max(
          0,
          parentMenuWidth - metrics.horizontalPadding * 2 - 24,
        ),
        icon: entry.icon,
        label: entry.label,
        metrics: metrics,
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    AppActionMenuItem entry,
    double menuWidth,
    AppActionMenuMetrics metrics,
  ) {
    final colors = Theme.of(context).colorScheme;
    final foreground = entry.destructive ? colors.error : colors.onSurface;
    return MenuItemButton(
      key: entry.itemKey,
      onPressed: entry.onPressed,
      style: _itemStyle(context, metrics, foreground: foreground),
      child: _itemContent(
        context,
        width: math.max(0, menuWidth - metrics.horizontalPadding * 2),
        icon: entry.icon,
        label: entry.label,
        shortcut: entry.shortcut,
        color: foreground,
        metrics: metrics,
      ),
    );
  }

  ButtonStyle _itemStyle(
    BuildContext context,
    AppActionMenuMetrics metrics, {
    Color? foreground,
  }) {
    final colors = Theme.of(context).colorScheme;
    return ButtonStyle(
      alignment: AlignmentDirectional.centerStart,
      minimumSize: WidgetStatePropertyAll(Size(0, metrics.rowHeight)),
      maximumSize: WidgetStatePropertyAll(
        Size(double.infinity, metrics.rowHeight),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: metrics.horizontalPadding),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(metrics.itemRadius),
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w400),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colors.onSurface.withValues(alpha: 0.38);
        }
        return foreground ?? colors.onSurface;
      }),
      overlayColor: WidgetStatePropertyAll(
        colors.onSurface.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _itemContent(
    BuildContext context, {
    required double width,
    required IconData icon,
    required String label,
    required AppActionMenuMetrics metrics,
    String? shortcut,
    Color? color,
  }) {
    final colors = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colors.onSurface;
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Icon(icon, size: metrics.iconSize, color: effectiveColor),
          SizedBox(width: metrics.iconGap),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: effectiveColor,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (shortcut case final value?) ...[
            SizedBox(width: metrics.shortcutGap),
            Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

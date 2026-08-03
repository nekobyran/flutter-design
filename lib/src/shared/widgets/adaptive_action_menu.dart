import 'dart:math' as math;

import 'package:flutter/material.dart';

typedef AppActionMenuButtonBuilder =
    Widget Function(BuildContext context, VoidCallback? showMenu);

/// Exposes whether an app action menu currently owns the top interaction layer.
abstract final class AppMenuLayer {
  static final List<VoidCallback> _closeCallbacks = [];

  static bool get isOpen => _closeCallbacks.isNotEmpty;

  static bool closeTop() {
    if (_closeCallbacks.isEmpty) return false;
    _closeCallbacks.last();
    return true;
  }

  static void _opened(VoidCallback close) => _closeCallbacks.add(close);

  static void _closed(VoidCallback close) => _closeCallbacks.remove(close);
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

  void _closeRootMenu() => _menuController?.close();

  void _handleOpen() {
    if (_registeredOpen) return;
    _registeredOpen = true;
    AppMenuLayer._opened(_closeRootMenu);
  }

  void _handleClose() {
    if (!_registeredOpen) return;
    _registeredOpen = false;
    AppMenuLayer._closed(_closeRootMenu);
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
    final screenWidth = MediaQuery.sizeOf(context).width;
    final menuWidth = math.min(448.0, math.max(0.0, screenWidth - 16));
    final desktop = _isDesktop(context);

    return MenuAnchor(
      consumeOutsideTap: true,
      onOpen: _handleOpen,
      onClose: _handleClose,
      style: _menuStyle(context, menuWidth),
      alignmentOffset: const Offset(0, 8),
      menuChildren: _buildEntries(context, widget.entries, menuWidth),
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

  MenuStyle _menuStyle(BuildContext context, double width) {
    final colors = Theme.of(context).colorScheme;
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: WidgetStatePropertyAll(
        colors.shadow.withValues(alpha: 0.28),
      ),
      elevation: const WidgetStatePropertyAll(8),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
      minimumSize: WidgetStatePropertyAll(Size(width, 0)),
      maximumSize: WidgetStatePropertyAll(Size(width, double.infinity)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  List<Widget> _buildEntries(
    BuildContext context,
    List<AppActionMenuEntry> entries,
    double menuWidth,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return [
      for (final entry in entries)
        switch (entry) {
          AppActionMenuDivider() => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(
              height: 1,
              thickness: 1,
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          AppActionMenuItem() => _buildItem(context, entry, menuWidth),
          AppActionSubmenu() => SubmenuButton(
            key: entry.itemKey,
            style: _itemStyle(context),
            menuStyle: _menuStyle(
              context,
              math.min(
                entry.wide ? 312.0 : 264.0,
                math.max(0.0, screenWidth - 16),
              ),
            ),
            submenuIcon: const WidgetStatePropertyAll(
              Icon(Icons.chevron_right_rounded, size: 16),
            ),
            menuChildren: _buildEntries(
              context,
              entry.entries,
              math.min(
                entry.wide ? 312.0 : 264.0,
                math.max(0.0, screenWidth - 16),
              ),
            ),
            child: _itemContent(
              context,
              width: math.max(0, menuWidth - 80),
              icon: entry.icon,
              label: entry.label,
            ),
          ),
        },
    ];
  }

  Widget _buildItem(
    BuildContext context,
    AppActionMenuItem entry,
    double menuWidth,
  ) {
    final colors = Theme.of(context).colorScheme;
    final foreground = entry.destructive ? colors.error : colors.onSurface;
    return MenuItemButton(
      key: entry.itemKey,
      onPressed: entry.onPressed,
      style: _itemStyle(context, foreground: foreground),
      child: _itemContent(
        context,
        width: math.max(0, menuWidth - 56),
        icon: entry.icon,
        label: entry.label,
        shortcut: entry.shortcut,
        color: foreground,
      ),
    );
  }

  ButtonStyle _itemStyle(BuildContext context, {Color? foreground}) {
    final colors = Theme.of(context).colorScheme;
    return ButtonStyle(
      alignment: AlignmentDirectional.centerStart,
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 28),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    String? shortcut,
    Color? color,
  }) {
    final colors = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colors.onSurface;
    return SizedBox(
      width: width,
      child: Row(
        children: [
          Icon(icon, size: 18, color: effectiveColor),
          const SizedBox(width: 20),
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
            const SizedBox(width: 16),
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

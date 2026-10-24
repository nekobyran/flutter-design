import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';
import 'app_auto_page_back_button.dart';

const appMasterDetailSelectionDuration = Duration(milliseconds: 160);

/// Shared pane header geometry for both master-detail page families.
///
/// The header owns its top safe-area inset. Keep pane surfaces edge-to-edge and
/// apply [SafeArea] with `top: false` to the pane body instead of wrapping the
/// whole pane. This keeps the title baseline stable when the same state moves
/// between compact and expanded presentations.
///
/// The 48dp leading slot is always reserved, even when no action is present, so
/// title geometry does not jump when adaptive layouts gain or lose Back/Menu.
///
/// A pane header is not a page header. The panes of one master-detail layout
/// share a single route, so "can the navigator pop?" answers a question about
/// the whole layout rather than about the pane. Exiting the layout is the master
/// pane's concern, so a host that needs that affordance passes an explicit
/// [leading], or opts into [automaticallyImplyLeading].
class AppMasterDetailPaneHeader extends StatelessWidget {
  const AppMasterDetailPaneHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.automaticallyImplyLeading = false,
    this.safeAreaLeft = true,
    this.safeAreaTop = true,
    this.safeAreaRight = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final bool automaticallyImplyLeading;
  final bool safeAreaLeft;
  final bool safeAreaTop;
  final bool safeAreaRight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final desktop = AppUiTokens.usesDesktopLayout(context);
    final leadingSize = desktop ? AppUiTokens.desktopHeaderLeadingSize : 48.0;
    final effectiveLeading =
        leading ??
        (automaticallyImplyLeading && AppAutoPageBackButton.isAvailable(context)
            ? const AppAutoPageBackButton(
                key: ValueKey('app-pane-header-auto-back'),
              )
            : null);
    return SafeArea(
      left: safeAreaLeft,
      top: safeAreaTop,
      right: safeAreaRight,
      bottom: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: desktop
              ? subtitle == null
                    ? AppUiTokens.desktopPaneHeaderHeight
                    : AppUiTokens.desktopPaneHeaderSubtitleHeight
              : subtitle == null
              ? 72
              : 84,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, desktop ? 4 : 8, 8, desktop ? 4 : 8),
          child: Row(
            children: [
              SizedBox(
                width: leadingSize,
                height: leadingSize,
                child: effectiveLeading ?? const SizedBox.shrink(),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

/// Material master-list row with an animated selected state and normal Ink
/// feedback. It is shared by standard master-detail demos and real settings
/// pages so route presentation cannot make taps feel unresponsive.
class AppMasterDetailSelectionTile extends StatelessWidget {
  const AppMasterDetailSelectionTile({
    super.key,
    required this.selected,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.leading,
    this.trailing,
    this.minTileHeight,
  });

  final bool selected;
  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback onTap;
  final double? minTileHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final desktop = AppUiTokens.usesDesktopLayout(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        desktop ? AppUiTokens.desktopSurfaceRadius : 20,
      ),
    );
    final targetColor = selected
        ? scheme.secondaryContainer
        : Colors.transparent;

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: targetColor),
      duration: reduceMotion ? Duration.zero : appMasterDetailSelectionDuration,
      curve: Curves.easeOutCubic,
      builder: (context, color, _) => Material(
        color: Colors.transparent,
        child: Ink(
          decoration: ShapeDecoration(
            color: color ?? targetColor,
            shape: shape,
          ),
          child: ListTile(
            minTileHeight:
                minTileHeight ??
                (desktop ? AppUiTokens.desktopItemMinHeight : 56),
            selected: selected,
            selectedTileColor: Colors.transparent,
            tileColor: Colors.transparent,
            selectedColor: scheme.onSecondaryContainer,
            shape: shape,
            leading: leading,
            title: title,
            subtitle: subtitle,
            trailing: trailing,
            enableFeedback: true,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

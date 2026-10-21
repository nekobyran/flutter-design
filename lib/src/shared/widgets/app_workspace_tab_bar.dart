import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../package/app_tabbed_workspace.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_ui_tokens.dart';
import 'app_acrylic_material.dart';

/// Reusable adaptive tab strip for workspace sessions and web pages.
///
/// Complies with Material 3 styling, supports drag-reordering via
/// [ReorderableListView], tab selection, asynchronous closing guarded by
/// [AppTabbedWorkspaceController.requestCloseTab], optional multi-window
/// tear-off, and responsive horizontal scrolling on narrow and desktop viewports.
class AppWorkspaceTabBar<T> extends StatelessWidget {
  const AppWorkspaceTabBar({
    super.key,
    required this.controller,
    required this.onNewTab,
    this.iconBuilder,
    this.titleBuilder,
    this.onTearOff,
  });

  /// The workspace controller managing tab states and sessions.
  final AppTabbedWorkspaceController<T> controller;

  /// Callback invoked when the user clicks the '+' new tab button.
  final VoidCallback onNewTab;

  /// Optional builder for custom tab icons. Falls back to a standard icon.
  final Widget Function(BuildContext context, AppWorkspaceTab<T> tab)?
  iconBuilder;

  /// Optional builder for custom tab titles. Falls back to [AppWorkspaceTab.title].
  final String Function(AppWorkspaceTab<T> tab)? titleBuilder;

  /// Optional callback for tearing off a tab into a standalone window.
  /// When null, the tear-off button is not shown.
  final ValueChanged<AppWorkspaceTab<T>>? onTearOff;

  static const double _minTabWidth = 100.0;
  static const double _maxTabWidth = 240.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hierarchy = theme.extension<AppSurfaceHierarchy>();
    final isDesktop = AppUiTokens.usesDesktopLayout(context);

    final selectedSurface =
        hierarchy?.navigationSelectionSurface ??
        (isDesktop
            ? Color.alphaBlend(
                colors.primary.withValues(
                  alpha: colors.brightness == Brightness.dark ? .20 : .12,
                ),
                colors.surface,
              )
            : colors.secondaryContainer);

    final selectedForeground =
        hierarchy?.navigationSelectionForeground ??
        (isDesktop ? colors.primary : colors.onSecondaryContainer);

    final textScaler = MediaQuery.textScalerOf(context);
    final barHeight = math.max(40.0, textScaler.scale(16.0) + 24.0);
    final backgroundColor = AppAcrylicMaterial.windowFill(
      context,
      colors.surface,
    );

    final compactButtonStyle = IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
      minimumSize: Size.zero,
      padding: const EdgeInsets.all(4),
    );

    return Material(
      color: backgroundColor,
      child: SizedBox(
        height: barHeight,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final tabs = controller.tabs;
            final selectedIdentity = controller.selectedTabIdentity;

            return Row(
              children: [
                Expanded(
                  child: ReorderableListView.builder(
                    scrollDirection: Axis.horizontal,
                    buildDefaultDragHandles: false,
                    itemCount: tabs.length,
                    onReorderItem: (int oldIndex, int newIndex) {
                      controller.reorderTab(tabs[oldIndex].identity, newIndex);
                    },
                    proxyDecorator:
                        (Widget child, int index, Animation<double> animation) {
                          return Material(
                            color: Colors.transparent,
                            elevation: 4,
                            shadowColor: colors.shadow.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            child: child,
                          );
                        },
                    itemBuilder: (context, index) {
                      final tab = tabs[index];
                      final isSelected = tab.identity == selectedIdentity;
                      final title = titleBuilder?.call(tab) ?? tab.title;
                      final icon =
                          iconBuilder?.call(context, tab) ??
                          Icon(
                            Icons.tab_rounded,
                            size: 16,
                            color: isSelected
                                ? selectedForeground
                                : colors.onSurfaceVariant,
                          );

                      return Container(
                        key: ValueKey<String>(
                          'workspace-tab-${tab.identity.value}',
                        ),
                        constraints: const BoxConstraints(
                          minWidth: _minTabWidth,
                          maxWidth: _maxTabWidth,
                        ),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? selectedSurface
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Semantics(
                          selected: isSelected,
                          label: title,
                          button: true,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Expanded(
                                child: ReorderableDragStartListener(
                                  index: index,
                                  child: Tooltip(
                                    message: title,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () =>
                                          controller.selectTab(tab.identity),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: Row(
                                          children: [
                                            icon,
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: isSelected
                                                          ? selectedForeground
                                                          : colors
                                                                .onSurfaceVariant,
                                                      fontWeight: isSelected
                                                          ? FontWeight.w600
                                                          : FontWeight.normal,
                                                    ),
                                              ),
                                            ),
                                            if (tab.hasUnsavedChanges) ...[
                                              const SizedBox(width: 4),
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: colors.primary,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (onTearOff != null)
                                IconButton(
                                  tooltip: '拆出新窗口',
                                  iconSize: 14,
                                  style: compactButtonStyle,
                                  icon: const Icon(Icons.open_in_new_rounded),
                                  onPressed: () => onTearOff!(tab),
                                ),
                              IconButton(
                                tooltip: '关闭标签',
                                iconSize: 14,
                                style: compactButtonStyle,
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  unawaited(
                                    controller.requestCloseTab(tab.identity),
                                  );
                                },
                              ),
                              const SizedBox(width: 2),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                KeyedSubtree(
                  key: const ValueKey('workspace-tab-bar-add-button'),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: IconButton(
                        tooltip: '新建标签',
                        icon: const Icon(Icons.add_rounded, size: 18),
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.all(6),
                        ),
                        onPressed: onNewTab,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

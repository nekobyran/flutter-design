import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_ui_tokens.dart';

import 'adaptive_master_detail_layout.dart';
import 'app_acrylic_material.dart';
import 'app_master_detail_pane_header.dart';
import 'app_page_header.dart';

/// Presentation mode for [AppAdaptiveConversationSidebar].
enum AppConversationSidebarVariant { chat, project }

@immutable
class AppConversationSidebarItem {
  const AppConversationSidebarItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
    this.enabled = true,
  });

  final String id;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool enabled;
}

@immutable
class AppConversationSidebarGroup {
  const AppConversationSidebarGroup({
    required this.id,
    required this.title,
    required this.items,
    this.subtitle,
    this.icon,
    this.initiallyExpanded = false,
  });

  final String id;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<AppConversationSidebarItem> items;
  final bool initiallyExpanded;
}

/// Adaptive master-detail sidebar for chat and project workspaces.
///
/// * [AppConversationSidebarVariant.chat] shows one conversation per row:
///   circular icon on the left, title and detail text on the right.
/// * [AppConversationSidebarVariant.project] shows expandable project groups;
///   group and child icons are optional.
/// * [titleOnly] renders the master list with titles only. Item subtitles and
///   decorative icons are hidden, while a single project group lists its items
///   directly without a redundant group header.
/// * Wide/landscape layouts render as a master-detail page.
/// * Narrow/portrait layouts render a list and push a standalone detail route.
class AppAdaptiveConversationSidebar extends StatefulWidget {
  const AppAdaptiveConversationSidebar.chat({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    required this.detailBuilder,
    this.title = '聊天',
    this.subtitle,
    this.topActions = const [],
    this.emptyDetail,
    this.masterWidth,
    this.breakpoint,
    this.titleOnly = false,
  }) : variant = AppConversationSidebarVariant.chat,
       groups = const [];

  const AppAdaptiveConversationSidebar.project({
    super.key,
    required this.groups,
    required this.selectedId,
    required this.onSelected,
    required this.detailBuilder,
    this.title = '工程',
    this.subtitle,
    this.topActions = const [],
    this.emptyDetail,
    this.masterWidth,
    this.breakpoint,
    this.titleOnly = false,
  }) : variant = AppConversationSidebarVariant.project,
       items = const [];

  final AppConversationSidebarVariant variant;
  final List<AppConversationSidebarItem> items;
  final List<AppConversationSidebarGroup> groups;
  final String? selectedId;
  final ValueChanged<String> onSelected;
  final Widget Function(BuildContext context, AppConversationSidebarItem item)
  detailBuilder;
  final String title;
  final String? subtitle;
  final List<Widget> topActions;
  final Widget? emptyDetail;
  final double? masterWidth;
  final double? breakpoint;
  final bool titleOnly;

  @override
  State<AppAdaptiveConversationSidebar> createState() =>
      _AppAdaptiveConversationSidebarState();
}

class _AppAdaptiveConversationSidebarState
    extends State<AppAdaptiveConversationSidebar>
    with TickerProviderStateMixin {
  late final Set<String> _expandedGroups = {
    for (final group in widget.groups)
      if (group.initiallyExpanded) group.id,
  };

  List<AppConversationSidebarItem> get _flatItems =>
      widget.variant == AppConversationSidebarVariant.chat
      ? widget.items
      : [for (final group in widget.groups) ...group.items];

  AppConversationSidebarItem? get _selectedItem {
    for (final item in _flatItems) {
      if (item.id == widget.selectedId) return item;
    }
    return _flatItems.isEmpty ? null : _flatItems.first;
  }

  void _select(
    BuildContext context,
    AppConversationSidebarItem item,
    bool wide,
  ) {
    if (!item.enabled) return;
    widget.onSelected(item.id);
    if (!wide) {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (routeContext) => Scaffold(
            key: const ValueKey('app-conversation-compact-detail-route'),
            // A pushed conversation detail is a content page: keep its
            // background opaque while the root and navigation retain material.
            backgroundColor: Theme.of(routeContext).colorScheme.surface,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPageHeader(title: item.title, subtitle: item.subtitle),
                Expanded(child: widget.detailBuilder(routeContext, item)),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedItem;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >=
            (widget.breakpoint ??
                AppAdaptiveMasterDetailLayout.breakpointFor(context));
        final master = _ConversationMasterPane(
          title: widget.title,
          subtitle: widget.subtitle,
          topActions: widget.topActions,
          variant: widget.variant,
          items: widget.items,
          groups: widget.groups,
          titleOnly: widget.titleOnly,
          expandedGroups: _expandedGroups,
          selectedId: widget.selectedId,
          onToggleGroup: (groupId) => setState(() {
            if (!_expandedGroups.add(groupId)) _expandedGroups.remove(groupId);
          }),
          onSelected: (item) => _select(context, item, wide),
        );

        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final navigationSurface =
            theme.extension<AppSurfaceHierarchy>()?.navigationSurface ??
            scheme.surfaceContainerLow;
        final masterSurface = AppAcrylicMaterial.navigationFill(
          context,
          navigationSurface,
        );
        if (!wide) {
          return Material(
            key: const ValueKey('app-conversation-compact-master-surface'),
            color: masterSurface,
            child: master,
          );
        }

        return AppAdaptiveMasterDetailLayout(
          masterWidth: widget.masterWidth,
          roundedDetail: true,
          masterKey: const ValueKey('app-conversation-master-surface'),
          detailKey: const ValueKey('app-conversation-detail-surface'),
          masterColor: masterSurface,
          // The conversation detail is content, not the window root or
          // navigation. Keep it opaque while the master remains translucent.
          detailColor: scheme.surface,
          master: master,
          detail: selected == null
              ? widget.emptyDetail ?? const _EmptyConversationDetail()
              : widget.detailBuilder(context, selected),
        );
      },
    );
  }
}

class _ConversationMasterPane extends StatelessWidget {
  const _ConversationMasterPane({
    required this.title,
    required this.subtitle,
    required this.topActions,
    required this.variant,
    required this.items,
    required this.groups,
    required this.titleOnly,
    required this.expandedGroups,
    required this.selectedId,
    required this.onToggleGroup,
    required this.onSelected,
  });

  final String title;
  final String? subtitle;
  final List<Widget> topActions;
  final AppConversationSidebarVariant variant;
  final List<AppConversationSidebarItem> items;
  final List<AppConversationSidebarGroup> groups;
  final bool titleOnly;
  final Set<String> expandedGroups;
  final String? selectedId;
  final ValueChanged<String> onToggleGroup;
  final ValueChanged<AppConversationSidebarItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final singleProject =
        titleOnly &&
        variant == AppConversationSidebarVariant.project &&
        groups.length == 1;
    final headerTitle = singleProject ? groups.single.title : title;
    final headerSubtitle = titleOnly ? null : subtitle;

    final children = <Widget>[];
    if (variant == AppConversationSidebarVariant.chat) {
      for (final item in items) {
        children.add(
          _ConversationItemTile(
            key: ValueKey('app-conversation-item-${item.id}'),
            item: item,
            selected: selectedId == item.id,
            titleOnly: titleOnly,
            onSelected: () => onSelected(item),
          ),
        );
      }
    } else if (singleProject) {
      for (final item in groups.single.items) {
        children.add(
          _ConversationItemTile(
            key: ValueKey('app-conversation-item-${item.id}'),
            item: item,
            selected: selectedId == item.id,
            titleOnly: titleOnly,
            onSelected: () => onSelected(item),
          ),
        );
      }
    } else {
      for (final group in groups) {
        children.add(
          _ConversationProjectGroupTile(
            group: group,
            expanded: expandedGroups.contains(group.id),
            selectedId: selectedId,
            titleOnly: titleOnly,
            onToggle: () => onToggleGroup(group.id),
            onSelected: onSelected,
          ),
        );
      }
    }

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppMasterDetailPaneHeader(
            title: headerTitle,
            subtitle: headerSubtitle,
            actions: topActions,
            automaticallyImplyLeading: true,
          ),
          Expanded(
            child: ListView(
              key: const ValueKey('app-conversation-sidebar-list'),
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationProjectGroupTile extends StatelessWidget {
  const _ConversationProjectGroupTile({
    required this.group,
    required this.expanded,
    required this.selectedId,
    required this.titleOnly,
    required this.onToggle,
    required this.onSelected,
  });

  final AppConversationSidebarGroup group;
  final bool expanded;
  final String? selectedId;
  final bool titleOnly;
  final VoidCallback onToggle;
  final ValueChanged<AppConversationSidebarItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final desktop = AppUiTokens.usesDesktopLayout(context);
    return Column(
      key: ValueKey('app-conversation-group-${group.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: titleOnly ? 0 : 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(
              desktop ? AppUiTokens.desktopSurfaceRadius : 18,
            ),
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: titleOnly
                    ? desktop
                          ? AppUiTokens.desktopCompactRowMinHeight
                          : 60
                    : desktop
                    ? AppUiTokens.desktopCompactRowMinHeight - 16
                    : 0,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 10 : 12,
                  vertical: titleOnly
                      ? desktop
                            ? 4
                            : 12
                      : desktop
                      ? 6
                      : 10,
                ),
                child: Row(
                  children: [
                    if (!titleOnly && group.icon != null) ...[
                      Icon(group.icon, size: 20, color: scheme.primary),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (titleOnly
                                        ? theme.textTheme.bodyMedium
                                        : theme.textTheme.titleSmall)
                                    ?.copyWith(
                                      fontWeight: titleOnly
                                          ? FontWeight.w600
                                          : FontWeight.w700,
                                    ),
                          ),
                          if (!titleOnly && group.subtitle != null)
                            Text(
                              group.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? .25 : 0,
                      duration: reduce
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Column(
                      children: [
                        for (final item in group.items)
                          _ConversationItemTile(
                            key: ValueKey('app-conversation-item-${item.id}'),
                            item: item,
                            selected: selectedId == item.id,
                            dense: true,
                            titleOnly: titleOnly,
                            onSelected: () => onSelected(item),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _ConversationItemTile extends StatelessWidget {
  const _ConversationItemTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onSelected,
    this.dense = false,
    this.titleOnly = false,
  });

  final AppConversationSidebarItem item;
  final bool selected;
  final VoidCallback onSelected;
  final bool dense;
  final bool titleOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurface;
    final desktop = AppUiTokens.usesDesktopLayout(context);
    if (titleOnly) {
      return Semantics(
        selected: selected,
        button: true,
        label: item.title,
        child: Material(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(
            desktop ? AppUiTokens.desktopSurfaceRadius : 20,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(
              desktop ? AppUiTokens.desktopSurfaceRadius : 20,
            ),
            onTap: item.enabled ? onSelected : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: desktop
                    ? AppUiTokens.desktopCompactRowMinHeight
                    : 60,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 10 : 16,
                  vertical: desktop ? 4 : 12,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Semantics(
        selected: selected,
        button: true,
        label: item.title,
        child: Material(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(
            desktop ? AppUiTokens.desktopSurfaceRadius : 20,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(
              desktop ? AppUiTokens.desktopSurfaceRadius : 20,
            ),
            onTap: item.enabled ? onSelected : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: desktop || dense ? 10 : 12,
                vertical: desktop ? 6 : (dense ? 8 : 10),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: desktop
                      ? AppUiTokens.desktopCompactRowMinHeight - 16
                      : 0,
                ),
                child: Row(
                  children: [
                    if (item.icon != null || !dense || desktop) ...[
                      if (desktop)
                        Icon(
                          item.icon ?? Icons.chat_bubble_rounded,
                          size: 18,
                          color: foreground,
                        )
                      else
                        CircleAvatar(
                          radius: dense ? 16 : 20,
                          backgroundColor: selected
                              ? scheme.onSecondaryContainer.withValues(
                                  alpha: .12,
                                )
                              : scheme.surfaceContainerHighest,
                          child: Icon(
                            item.icon ?? Icons.chat_bubble_rounded,
                            size: dense ? 17 : 20,
                            color: selected
                                ? foreground
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: foreground,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          if (item.subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: selected
                                    ? foreground.withValues(alpha: .78)
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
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

class _EmptyConversationDetail extends StatelessWidget {
  const _EmptyConversationDetail();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Text(
        '选择一个项目',
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
    );
  }
}

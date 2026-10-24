import 'package:flutter/material.dart';

import '../shared/widgets/adaptive_action_menu.dart';
import '../shared/widgets/adaptive_master_detail_layout.dart';
import '../shared/widgets/adaptive_navigation_bar.dart';
import '../shared/widgets/app_master_detail_pane_header.dart';

/// Copy this sample into a Flutter project and replace labels, callbacks and the
/// detail builder with real product data.
///
/// Compact widths keep the master page in place and push the detail as a real
/// route. Wide widths render the same master/detail semantics as two flush panes.
class StandardAdaptivePageSample extends StatelessWidget {
  const StandardAdaptivePageSample({
    super.key,
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.detailBuilder,
    required this.actions,
  });

  final String title;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final Widget Function(BuildContext context, int index) detailBuilder;
  final List<AppActionMenuEntry> actions;

  Future<void> _openCompactDetail(BuildContext context, int index) async {
    onItemSelected(index);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => Scaffold(
          body: Material(
            color: Theme.of(routeContext).colorScheme.surface,
            child: SafeArea(
              child: Column(
                children: [
                  AppMasterDetailPaneHeader(
                    title: items[index],
                    leading: IconButton(
                      tooltip: '返回',
                      onPressed: () => Navigator.of(routeContext).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  Expanded(child: detailBuilder(routeContext, index)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >=
            AppAdaptiveMasterDetailLayout.expandedBreakpoint;
        if (!wide) {
          return Material(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              child: Column(
                children: [
                  _SamplePaneHeader(title: title, actions: actions),
                  Expanded(
                    child: _StandardItemList(
                      items: items,
                      selectedIndex: -1,
                      onItemSelected: (index) =>
                          _openCompactDetail(context, index),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return AppAdaptiveMasterDetailLayout(
          master: SafeArea(
            child: Column(
              children: [
                _SamplePaneHeader(title: title, actions: actions),
                Expanded(
                  child: _StandardItemList(
                    items: items,
                    selectedIndex: selectedIndex,
                    onItemSelected: onItemSelected,
                  ),
                ),
              ],
            ),
          ),
          detail: SafeArea(
            child: Column(
              children: [
                AppMasterDetailPaneHeader(title: items[selectedIndex]),
                Expanded(child: detailBuilder(context, selectedIndex)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SamplePaneHeader extends StatelessWidget {
  const _SamplePaneHeader({required this.title, required this.actions});

  final String title;
  final List<AppActionMenuEntry> actions;

  @override
  Widget build(BuildContext context) {
    return AppMasterDetailPaneHeader(
      title: title,
      actions: [
        AppAdaptiveActionMenu(
          semanticLabel: '$title 操作菜单',
          entries: actions,
          builder: (context, showMenu) => IconButton(
            tooltip: '更多操作',
            onPressed: showMenu,
            icon: const Icon(Icons.more_vert_rounded),
          ),
        ),
      ],
    );
  }
}

class _StandardItemList extends StatelessWidget {
  const _StandardItemList({
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      itemBuilder: (context, index) => ListTile(
        selected: index == selectedIndex,
        title: Text(items[index]),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => onItemSelected(index),
      ),
    );
  }
}

/// One destination model drives a vertical landscape NavigationRail and a
/// portrait NavigationBar without remounting the supplied [child].
class StandardNavigationShellSample extends StatelessWidget {
  const StandardNavigationShellSample({
    super.key,
    required this.child,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final Widget child;
  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return AppAdaptiveNavigationBar(
      destinations: destinations,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      child: child,
    );
  }
}

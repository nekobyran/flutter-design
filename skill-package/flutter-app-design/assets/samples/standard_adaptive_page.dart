import 'package:flutter/material.dart';

import '../widgets/adaptive_action_menu.dart';
import '../widgets/adaptive_navigation_bar.dart';

/// Copy this sample into a Flutter project and replace the supplied labels,
/// callbacks and detail widget with real product data.
class StandardAdaptivePageSample extends StatelessWidget {
  const StandardAdaptivePageSample({
    super.key,
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    required this.detail,
    required this.actions,
  });

  final String title;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;
  final Widget detail;
  final List<AppActionMenuEntry> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          AppAdaptiveActionMenu(
            semanticLabel: '$title 操作菜单',
            entries: actions,
            builder: (context, showMenu) => IconButton(
              tooltip: '更多操作',
              onPressed: showMenu,
              icon: const Icon(Icons.more_vert),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 900 &&
                constraints.maxWidth > constraints.maxHeight;
            final list = _StandardItemList(
              items: items,
              selectedIndex: selectedIndex,
              onItemSelected: onItemSelected,
            );

            if (!wide) {
              return list;
            }

            return Row(
              children: [
                SizedBox(width: 320, child: list),
                const VerticalDivider(width: 1),
                Expanded(child: detail),
              ],
            );
          },
        ),
      ),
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
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        return ListTile(
          selected: index == selectedIndex,
          title: Text(items[index]),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => onItemSelected(index),
        );
      },
    );
  }
}

/// One destination model drives a vertical landscape NavigationRail and a
/// portrait NavigationBar.
class StandardNavigationShellSample extends StatelessWidget {
  const StandardNavigationShellSample({
    super.key,
    required this.body,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final Widget body;
  final List<AppNavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return AppAdaptiveNavigationBar(
      body: body,
      destinations: destinations,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
    );
  }
}

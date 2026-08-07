import 'package:flutter/material.dart';

class AppDestination {
  const AppDestination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppAdaptiveNavigationBar extends StatelessWidget {
  const AppAdaptiveNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.child,
  });

  static const desktopBreakpoint = 840.0;
  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= desktopBreakpoint;
    return Scaffold(
      body: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Row(
          children: [
            Visibility(
              visible: desktop,
              child: SafeArea(
                right: false,
                child: NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Tooltip(
                      message: '搜索组件',
                      child: FilledButton.tonalIcon(
                        onPressed: () => onDestinationSelected(1),
                        icon: const Icon(Icons.search_rounded),
                        label: const SizedBox.shrink(),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(56, 56),
                          maximumSize: const Size(56, 56),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),
                  destinations: [
                    for (final item in destinations)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon),
                        label: Text(item.label),
                      ),
                  ],
                ),
              ),
            ),
            Visibility(
              visible: desktop,
              child: const VerticalDivider(width: 1),
            ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: desktop
          ? null
          : SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                destinations: [
                  for (final item in destinations)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                    ),
                ],
              ),
            ),
    );
  }
}

import 'package:flutter/material.dart';

import 'pages/components/components_page.dart';
import 'pages/overview/overview_page.dart';
import 'pages/settings/settings_page.dart';
import 'pages/theme_lab/theme_lab_page.dart';
import 'shared/widgets/adaptive_navigation_bar.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.themeMode,
    required this.seedColor,
    required this.onThemeModeChanged,
    required this.onSeedColorChanged,
  });
  final ThemeMode themeMode;
  final Color seedColor;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Color> onSeedColorChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  static const _destinations = [
    AppDestination(
      '概览',
      Icons.space_dashboard_outlined,
      Icons.space_dashboard_rounded,
    ),
    AppDestination('组件', Icons.widgets_outlined, Icons.widgets_rounded),
    AppDestination('主题', Icons.palette_outlined, Icons.palette_rounded),
    AppDestination('设置', Icons.tune_outlined, Icons.tune_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final pages = [
      OverviewPage(onExplore: () => setState(() => _index = 1)),
      const ComponentsPage(),
      ThemeLabPage(
        seedColor: widget.seedColor,
        onSeedColorChanged: widget.onSeedColorChanged,
      ),
      SettingsPage(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
    ];
    return AppAdaptiveNavigationBar(
      destinations: _destinations,
      selectedIndex: _index,
      onDestinationSelected: (value) => setState(() => _index = value),
      child: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
        ),
      ),
    );
  }
}

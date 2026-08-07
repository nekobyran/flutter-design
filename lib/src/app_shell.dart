import 'package:flutter/material.dart';

import 'pages/components/components_page.dart';
import 'pages/overview/overview_page.dart';
import 'pages/settings/settings_page.dart';
import 'pages/theme_lab/theme_lab_page.dart';
import 'shared/widgets/adaptive_navigation_bar.dart';

class AppShellController {
  VoidCallback? _handleEscape;

  void handleEscape() => _handleEscape?.call();
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.themeMode,
    required this.seedColor,
    required this.onThemeModeChanged,
    required this.onSeedColorChanged,
  });
  final AppShellController controller;
  final ThemeMode themeMode;
  final Color seedColor;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Color> onSeedColorChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ComponentsPageState> _componentsKey =
      GlobalKey<ComponentsPageState>();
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
  void initState() {
    super.initState();
    widget.controller._handleEscape = _handleEscape;
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._handleEscape = null;
      widget.controller._handleEscape = _handleEscape;
    }
  }

  @override
  void dispose() {
    widget.controller._handleEscape = null;
    super.dispose();
  }

  void _handleEscape() {
    if (_index == 1 && _componentsKey.currentState?.handleEscape() == true) {
      return;
    }
    if (_index != 0) setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final pages = [
      OverviewPage(onExplore: () => setState(() => _index = 1)),
      ComponentsPage(key: _componentsKey),
      ThemeLabPage(
        seedColor: widget.seedColor,
        onSeedColorChanged: widget.onSeedColorChanged,
      ),
      SettingsPage(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
    ];
    final edgeToEdgeSettings =
        _index == 3 && MediaQuery.sizeOf(context).width >= 920;
    return AppAdaptiveNavigationBar(
      destinations: _destinations,
      selectedIndex: _index,
      onDestinationSelected: (value) => setState(() => _index = value),
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: KeyedSubtree(
          key: ValueKey(_index),
          child: edgeToEdgeSettings
              ? pages[_index]
              : SafeArea(bottom: false, child: pages[_index]),
        ),
      ),
    );
  }
}

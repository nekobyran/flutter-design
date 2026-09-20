import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';

import 'pages/animation/animation_page.dart';
import 'pages/catalog/control_catalog_page.dart';
import 'pages/pages/pages_page.dart';
import 'pages/rules/rules_page.dart';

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
    this.backdropRequested = false,
    this.backdropEffective = false,
    this.backdropSupported = false,
    this.backdropReason = 'disabled',
    this.onBackdropChanged,
  });

  final AppShellController controller;
  final ThemeMode themeMode;
  final Color seedColor;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Color> onSeedColorChanged;
  final bool backdropRequested;
  final bool backdropEffective;
  final bool backdropSupported;
  final String backdropReason;
  final ValueChanged<bool>? onBackdropChanged;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _destinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.widgets_outlined),
      selectedIcon: Icon(Icons.widgets_rounded),
      label: '控件',
    ),
    NavigationDestination(
      icon: Icon(Icons.web_asset_outlined),
      selectedIcon: Icon(Icons.web_asset_rounded),
      label: '页面',
    ),
    NavigationDestination(
      icon: Icon(Icons.animation_outlined),
      selectedIcon: Icon(Icons.animation_rounded),
      label: '动画',
    ),
    NavigationDestination(
      icon: Icon(Icons.rule_folder_outlined),
      selectedIcon: Icon(Icons.rule_folder_rounded),
      label: '规则',
    ),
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
    if (_index != 0) setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= 840;
    final page = switch (_index) {
      0 => const ControlCatalogPage(),
      1 => PagesPage(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
        backdropRequested: widget.backdropRequested,
        backdropEffective: widget.backdropEffective,
        backdropSupported: widget.backdropSupported,
        backdropReason: widget.backdropReason,
        onBackdropChanged: widget.onBackdropChanged,
      ),
      2 => const AnimationPage(),
      _ => const RulesPage(),
    };

    final content = SafeArea(
      bottom: false,
      child: AppContentPageSwitcher(
        child: KeyedSubtree(key: ValueKey(_index), child: page),
      ),
    );

    return Scaffold(
      body: ColoredBox(
        color: FdSurfaceTheme.of(context).root,
        child: Row(
          children: [
            if (desktop)
              SafeArea(
                right: false,
                child: NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (value) =>
                      setState(() => _index = value),
                  groupAlignment: 0,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final destination in _destinations)
                      NavigationRailDestination(
                        icon: destination.icon,
                        selectedIcon: destination.selectedIcon,
                        label: Text(destination.label),
                      ),
                  ],
                ),
              ),
            Expanded(child: content),
          ],
        ),
      ),
      bottomNavigationBar: desktop
          ? null
          : SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (value) =>
                    setState(() => _index = value),
                destinations: _destinations,
              ),
            ),
    );
  }
}

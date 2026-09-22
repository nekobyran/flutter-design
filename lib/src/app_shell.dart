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
  late final AppAdaptiveNavigationController _navigationController;

  static const _destinations = <AppDestination>[
    AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
    AppDestination('页面', Icons.web_asset_outlined, Icons.web_asset_rounded),
    AppDestination('动画', Icons.animation_outlined, Icons.animation_rounded),
    AppDestination('规则', Icons.rule_folder_outlined, Icons.rule_folder_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _navigationController = AppAdaptiveNavigationController();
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
    _navigationController.dispose();
    super.dispose();
  }

  void _handleEscape() => _navigationController.select(0);

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const ControlCatalogPage(),
      PagesPage(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
        backdropRequested: widget.backdropRequested,
        backdropEffective: widget.backdropEffective,
        backdropSupported: widget.backdropSupported,
        backdropReason: widget.backdropReason,
        onBackdropChanged: widget.onBackdropChanged,
      ),
      const AnimationPage(),
      const RulesPage(),
    ];

    return AppAdaptiveNavigationBar(
      controller: _navigationController,
      destinations: _destinations,
      appTitle: 'Luma UI Lab',
      appIcon: Icons.auto_awesome_mosaic_rounded,
      quickActions: <AppNavigationQuickAction>[
        AppNavigationQuickAction(
          label: '搜索控件',
          icon: Icons.search_rounded,
          onPressed: () => _navigationController.select(0),
        ),
      ],
      child: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<int>(
          valueListenable: _navigationController,
          builder: (context, index, _) =>
              _PersistentTopLevelPages(index: index, pages: pages),
        ),
      ),
    );
  }
}

class _PersistentTopLevelPages extends StatelessWidget {
  const _PersistentTopLevelPages({required this.index, required this.pages});

  final int index;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var pageIndex = 0; pageIndex < pages.length; pageIndex++)
          Offstage(
            key: ValueKey('app-top-level-page-$pageIndex'),
            offstage: pageIndex != index,
            child: TickerMode(
              enabled: pageIndex == index,
              child: ExcludeSemantics(
                excluding: pageIndex != index,
                child: pages[pageIndex],
              ),
            ),
          ),
      ],
    );
  }
}

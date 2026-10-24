import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart'
    show AppTextScalePreferences;

import 'pages/animation/animation_page.dart';
import 'pages/catalog/control_catalog_page.dart';
import 'pages/pages/pages_page.dart';
import 'pages/plugins/plugins_page.dart';
import 'pages/rules/rules_page.dart';
import 'shared/widgets/adaptive_navigation_bar.dart';

import 'theme/app_theme.dart';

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
    required this.showNavigationTitle,
    this.acrylicMaterialEnabled = true,
    this.acrylicMaterialAvailable = false,
    required this.onThemeModeChanged,
    required this.onSeedColorChanged,
    required this.onShowNavigationTitleChanged,
    this.onAcrylicMaterialChanged,
    this.textPreferences,
  });

  final AppShellController controller;
  final ThemeMode themeMode;
  final Color seedColor;
  final bool showNavigationTitle;
  final bool acrylicMaterialEnabled;
  final bool acrylicMaterialAvailable;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Color> onSeedColorChanged;
  final ValueChanged<bool> onShowNavigationTitleChanged;
  final ValueChanged<bool>? onAcrylicMaterialChanged;
  final AppTextScalePreferences? textPreferences;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final AppAdaptiveNavigationController _navigationController;

  static const _destinations = <AppDestination>[
    AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
    AppDestination('页面', Icons.web_asset_outlined, Icons.web_asset_rounded),
    AppDestination('动画', Icons.animation_outlined, Icons.animation_rounded),
    AppDestination('插件', Icons.extension_outlined, Icons.extension_rounded),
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

  void _handleEscape() {
    _navigationController.select(0);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const ControlCatalogPage(),
      PagesPage(
        textPreferences: widget.textPreferences,
        themeMode: widget.themeMode,
        showNavigationTitle: widget.showNavigationTitle,
        acrylicMaterialEnabled: widget.acrylicMaterialEnabled,
        acrylicMaterialAvailable: widget.acrylicMaterialAvailable,
        onThemeModeChanged: widget.onThemeModeChanged,
        onShowNavigationTitleChanged: widget.onShowNavigationTitleChanged,
        onAcrylicMaterialChanged: widget.onAcrylicMaterialChanged,
      ),

      const AnimationPage(),
      const PluginsPage(),
      const RulesPage(),
    ];

    final surfaces = Theme.of(context).extension<AppSurfaceHierarchy>();
    return AppAdaptiveNavigationBar(
      controller: _navigationController,
      destinations: _destinations,
      appTitle: 'Luma UI Lab',
      appIcon: Icons.auto_awesome_rounded,
      showTitle: widget.showNavigationTitle,
      sidebarResizable: true,
      surfaceColor: surfaces?.navigationSurface,
      outlineColor: surfaces?.navigationOutline,
      quickActions: [
        AppNavigationQuickAction(
          label: '搜索控件',
          icon: Icons.search_rounded,
          onPressed: () => _navigationController.select(0),
        ),
      ],
      pages: [
        for (final page in pages)
          SafeArea(top: false, bottom: false, child: page),
      ],
    );
  }
}

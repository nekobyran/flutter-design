import 'package:flutter/material.dart';

import 'pages/animation/animation_page.dart';
import 'pages/catalog/control_catalog_page.dart';
import 'pages/pages/pages_page.dart';
import 'pages/rules/rules_page.dart';
import 'shared/widgets/adaptive_navigation_bar.dart';
import 'shared/widgets/app_content_page_switcher.dart';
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

  void _handleEscape() {
    _navigationController.select(0);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const ControlCatalogPage(),
      PagesPage(
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      const AnimationPage(),
      const RulesPage(),
    ];

    return ValueListenableBuilder<int>(
      valueListenable: _navigationController,
      builder: (context, index, _) {
        final surfaces = Theme.of(context).extension<AppSurfaceHierarchy>();
        final content = SafeArea(
          bottom: false,
          child: _PersistentTopLevelPages(index: index, pages: pages),
        );
                return AppAdaptiveNavigationBar(
          controller: _navigationController,
          destinations: _destinations,


          appTitle: 'Luma UI Lab',
          appIcon: Icons.auto_awesome_rounded,
          surfaceColor: surfaces?.navigationSurface,
          outlineColor: surfaces?.navigationOutline,
          quickActions: [
            AppNavigationQuickAction(
              label: '搜索控件',
              icon: Icons.search_rounded,
              onPressed: () => _navigationController.select(0),
            ),
          ],
          child: content,
        );
      },
    );
  }
}

class _PersistentTopLevelPages extends StatelessWidget {
  const _PersistentTopLevelPages({required this.index, required this.pages});

  final int index;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var pageIndex = 0; pageIndex < pages.length; pageIndex++)
          IgnorePointer(
            ignoring: pageIndex != index,
            child: ExcludeSemantics(
              excluding: pageIndex != index,
              child: TickerMode(
                enabled: pageIndex == index,
                child: AnimatedOpacity(
                  key: ValueKey('app-top-level-page-$pageIndex'),
                  opacity: pageIndex == index ? 1 : 0,
                  duration: reduceMotion
                      ? Duration.zero
                      : appContentPageTransitionDuration,
                  curve: Curves.easeOut,
                  child: pages[pageIndex],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

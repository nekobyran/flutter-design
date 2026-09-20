import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';

import 'app_shell.dart';
import 'shared/windows_app_shell.dart';
import 'theme/app_theme.dart';

class LumaShowcaseApp extends StatefulWidget {
  const LumaShowcaseApp({super.key});

  @override
  State<LumaShowcaseApp> createState() => _LumaShowcaseAppState();
}

class _LumaShowcaseAppState extends State<LumaShowcaseApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppShellController _shellController = AppShellController();
  ThemeMode _themeMode = ThemeMode.system;
  Color _seedColor = const Color(0xFF6750A4);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Flutter Design 控件库',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
      ),
      darkTheme: AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.dark,
      ),
      builder: (context, child) => AppWindowsShell(
        navigatorKey: _navigatorKey,
        title: 'Flutter Design 控件库',
        titleIcon: Icons.auto_awesome_mosaic_rounded,
        closeTopTransientLayer: AppMenuLayer.closeTop,
        onRootEscape: _shellController.handleEscape,
        child: child ?? const SizedBox.shrink(),
      ),
      home: AppShell(
        controller: _shellController,
        themeMode: _themeMode,
        seedColor: _seedColor,
        onThemeModeChanged: (value) => setState(() => _themeMode = value),
        onSeedColorChanged: (value) => setState(() => _seedColor = value),
      ),
    );
  }
}

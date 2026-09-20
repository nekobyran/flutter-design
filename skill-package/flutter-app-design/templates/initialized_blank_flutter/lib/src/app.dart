import 'dart:async';

import 'package:flutter/material.dart';

import 'pages/home/home_page.dart';
import 'shared/windows_app_shell.dart';
import 'shared/windows_backdrop_controller.dart';
import 'theme/app_surface_theme.dart';
import 'theme/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  static const _title = 'Flutter App';
  static const _seedColor = Color(0xFF6750A4);
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final WindowsBackdropController _backdrop = WindowsBackdropController.instance;

  @override
  void initState() {
    super.initState();
    _backdrop.addListener(_handleBackdropChanged);
    unawaited(_backdrop.initialize());
  }

  void _handleBackdropChanged() {
    if (mounted) setState(() {});
  }

  void _setBackdropEnabled(bool enabled) {
    unawaited(_backdrop.setEnabled(enabled));
  }

  @override
  void dispose() {
    _backdrop.removeListener(_handleBackdropChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surfaceMode = _backdrop.effective
        ? AppSurfaceMode.backdrop
        : AppSurfaceMode.opaque;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: _title,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        surfaceMode: surfaceMode,
      ),
      darkTheme: AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.dark,
        surfaceMode: surfaceMode,
      ),
      builder: (context, child) => AppWindowsShell(
        navigatorKey: _navigatorKey,
        title: _title,
        titleIcon: Icons.apps_rounded,
        closeTopTransientLayer: () => false,
        child: child ?? const SizedBox.shrink(),
      ),
      home: HomePage(
        backdropRequested: _backdrop.requested,
        backdropEffective: _backdrop.effective,
        backdropSupported: _backdrop.supported,
        backdropReason: _backdrop.reason,
        onBackdropChanged: _setBackdropEnabled,
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';

import 'app_shell.dart';
import 'shared/windows_app_shell.dart';
import 'shared/windows_backdrop_controller.dart';
import 'theme/app_theme.dart';

class LumaShowcaseApp extends StatefulWidget {
  const LumaShowcaseApp({super.key, this.viewId});

  final int? viewId;

  @override
  State<LumaShowcaseApp> createState() => _LumaShowcaseAppState();
}

class _LumaShowcaseAppState extends State<LumaShowcaseApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppShellController _shellController = AppShellController();
  final WindowsBackdropController _backdrop = WindowsBackdropController.instance;
  ThemeMode _themeMode = ThemeMode.system;
  Color _seedColor = const Color(0xFF6750A4);

  @override
  void initState() {
    super.initState();
    _backdrop.addListener(_handleBackdropChanged);
    unawaited(_initializeBackdrop());
  }

  Future<void> _initializeBackdrop() async {
    await _backdrop.initialize();
    final viewId = widget.viewId;
    if (viewId != null) await _backdrop.applyToView(viewId);
    if (mounted) setState(() {});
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
    final effectiveBackdrop = _backdrop.effectiveForView(widget.viewId);
    final surfaceMode = effectiveBackdrop
        ? FdSurfaceMode.backdrop
        : FdSurfaceMode.opaque;
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Flutter Design 控件库',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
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
        title: 'Flutter Design 控件库',
        titleIcon: Icons.auto_awesome_mosaic_rounded,
        closeTopTransientLayer: () => AppMenuLayer.closeTopFor(context),
        onRootEscape: _shellController.handleEscape,
        child: child ?? const SizedBox.shrink(),
      ),
      home: AppShell(
        controller: _shellController,
        themeMode: _themeMode,
        seedColor: _seedColor,
        onThemeModeChanged: (value) => setState(() => _themeMode = value),
        onSeedColorChanged: (value) => setState(() => _seedColor = value),
        backdropRequested: _backdrop.requested,
        backdropEffective: effectiveBackdrop,
        backdropSupported: _backdrop.supported,
        backdropReason: _backdrop.reason,
        onBackdropChanged: _setBackdropEnabled,
      ),
    );
  }
}

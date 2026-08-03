import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shell.dart';
import 'shared/window_chrome.dart';
import 'shared/widgets/adaptive_action_menu.dart';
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

  void _handleEscape() {
    if (AppMenuLayer.closeTop()) return;
    final navigator = _navigatorKey.currentState;
    if (navigator?.canPop() == true) {
      navigator?.maybePop();
      return;
    }
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return;
    }
    _shellController.handleEscape();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Luma UI Lab',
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
      builder: (context, child) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _handleEscape,
        },
        child: Focus(
          autofocus: true,
          child: WindowChrome(child: child ?? const SizedBox.shrink()),
        ),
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

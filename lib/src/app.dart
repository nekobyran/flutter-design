import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'shared/window_chrome.dart';
import 'theme/app_theme.dart';

class LumaShowcaseApp extends StatefulWidget {
  const LumaShowcaseApp({super.key});

  @override
  State<LumaShowcaseApp> createState() => _LumaShowcaseAppState();
}

class _LumaShowcaseAppState extends State<LumaShowcaseApp> {
  ThemeMode _themeMode = ThemeMode.system;
  Color _seedColor = const Color(0xFF6750A4);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      builder: (context, child) =>
          WindowChrome(child: child ?? const SizedBox.shrink()),
      home: AppShell(
        themeMode: _themeMode,
        seedColor: _seedColor,
        onThemeModeChanged: (value) => setState(() => _themeMode = value),
        onSeedColorChanged: (value) => setState(() => _seedColor = value),
      ),
    );
  }
}

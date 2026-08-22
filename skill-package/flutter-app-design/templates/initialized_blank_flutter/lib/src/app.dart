import 'package:flutter/material.dart';

import 'pages/home/home_page.dart';
import 'shared/windows_app_shell.dart';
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: _title,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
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
        title: _title,
        titleIcon: Icons.apps_rounded,
        closeTopTransientLayer: () => false,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const HomePage(),
    );
  }
}

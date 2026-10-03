import 'package:dynamic_color/dynamic_color.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/platform/app_windows_backdrop_controller.dart';
import 'package:flutter/material.dart';

import 'pages/home/home_page.dart';
import 'shared/windows_app_shell.dart';
import 'theme/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with SingleTickerProviderStateMixin {
  static const _title = 'Flutter App';
  static const _seedColor = Color(0xFF6750A4);
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  late final AppWindowsBackdropController _windowsBackdrop;

  @override
  void initState() {
    super.initState();
    _windowsBackdrop = AppWindowsBackdropController(
      vsync: this,
      platform: _windowsBackdropPlatform,
      dark:
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
    )..addListener(_updateWindowsBackdrop);
    unawaited(_windowsBackdrop.initialize());
  }

  @override
  void dispose() {
    _windowsBackdrop.removeListener(_updateWindowsBackdrop);
    _windowsBackdrop.dispose();
    unawaited(_windowsBackdropPlatform.dispose());
    super.dispose();
  }

  void _updateWindowsBackdrop() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _windowsBackdrop.setReducedMotion(MediaQuery.disableAnimationsOf(context));
    unawaited(
      _windowsBackdrop.setDark(
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp(
        navigatorKey: _navigatorKey,
        title: _title,
        debugShowCheckedModeBanner: false,
        color: _windowsBackdrop.nativeActive ? Colors.transparent : null,
        themeMode: ThemeMode.system,
        theme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.light,
          colorScheme: lightDynamic,
          transparentWindow: _windowsBackdrop.nativeActive,
          windowsFontFallback:
              !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
        ),
        darkTheme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.dark,
          colorScheme: darkDynamic,
          transparentWindow: _windowsBackdrop.nativeActive,
          windowsFontFallback:
              !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
        ),
        builder: (context, child) {
          final content = child ?? const SizedBox.shrink();
          return AppWindowsShell(
            navigatorKey: _navigatorKey,
            title: _title,
            closeTopTransientLayer: () => false,
            // One window root owns the live native material across every page.
            nativeMaterialVisible: _windowsBackdrop.nativeActive,
            materialAnimation: _windowsBackdrop.progress,
            child: content,
          );
        },
        home: const HomePage(),
      ),
    );
  }
}

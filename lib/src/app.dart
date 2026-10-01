import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shell.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/widgets/adaptive_action_menu.dart';
import 'shared/widgets/windows_backdrop_material.dart';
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
  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  StreamSubscription<bool>? _windowsBackdropSubscription;
  ThemeMode _themeMode = ThemeMode.system;

  Color _seedColor = const Color(0xFF6750A4);
  bool _showNavigationTitle = true;
  bool _windowsBackdropEnabled = false;
  String? _wallpaperPath;

  static const int _backdropRegistrationAttempts = 20;
  static const Duration _backdropRegistrationRetryDelay = Duration(
    milliseconds: 75,
  );

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      _windowsBackdropSubscription = _windowsBackdropPlatform.activeChanges
          .distinct()
          .listen((enabled) {
            if (!mounted || enabled == _windowsBackdropEnabled) return;
            setState(() => _windowsBackdropEnabled = enabled);
          });
    }
    _initializeWindowsBackdrop();
  }

  @override
  void dispose() {
    unawaited(_windowsBackdropSubscription?.cancel());
    unawaited(_windowsBackdropPlatform.dispose());
    super.dispose();
  }

  Future<void> _initializeWindowsBackdrop() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return;
    // The Windows runner registers the backdrop channel while the Flutter
    // engine is still starting, so the first frame can race that registration
    // and see a MissingPluginException. Retry briefly; only a definitive
    // platform answer or an exhausted retry budget falls back to opaque.
    for (var attempt = 0; attempt < _backdropRegistrationAttempts; attempt++) {
      if (!mounted) return;
      try {
        if (!await _windowsBackdropPlatform.isSupported()) return;
        final enabled = await _windowsBackdropPlatform.setEnabled(true);
        if (!mounted || !enabled) return;
        final wallpaperPath = await _windowsBackdropPlatform.wallpaperPath();
        if (!mounted) return;
        setState(() {
          _windowsBackdropEnabled = true;
          _wallpaperPath = wallpaperPath;
        });
        return;
      } on MissingPluginException {
        await Future<void>.delayed(_backdropRegistrationRetryDelay);
      } on PlatformException {
        // Opaque Material surfaces remain the deterministic fallback.
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // The OS dynamic color scheme replaces the seed palette verbatim wherever
    // the platform exposes one; the seed stays the fallback on platforms
    // without dynamic color, so the theme picker keeps working there.
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Flutter Design 控件库',
        debugShowCheckedModeBanner: false,
        themeMode: _themeMode,
        theme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.light,
          colorScheme: lightDynamic,
          transparentWindow: _windowsBackdropEnabled,
          windowsFontFallback:
              !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
        ),
        darkTheme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.dark,
          colorScheme: darkDynamic,
          transparentWindow: _windowsBackdropEnabled,
          windowsFontFallback:
              !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
        ),

        builder: (context, child) {
          final content = child ?? const SizedBox.shrink();
          return AppWindowsShell(
            navigatorKey: _navigatorKey,
            title: 'Flutter Design 控件库',
            closeTopTransientLayer: AppMenuLayer.closeTop,
            onRootEscape: _shellController.handleEscape,
            // The desktop material is painted under the shell's translucent
            // background layers, so cards, menus, dialogs and pushed pages stay
            // opaque above it.
            child: _windowsBackdropEnabled
                ? WindowsBackdropMaterial(
                    wallpaperPath: _wallpaperPath,
                    child: content,
                  )
                : content,
          );
        },
        home: AppShell(
          controller: _shellController,
          themeMode: _themeMode,
          seedColor: _seedColor,
          showNavigationTitle: _showNavigationTitle,
          onThemeModeChanged: (value) => setState(() => _themeMode = value),
          onSeedColorChanged: (value) => setState(() => _seedColor = value),
          onShowNavigationTitleChanged: (value) =>
              setState(() => _showNavigationTitle = value),
        ),
      ),
    );
  }
}

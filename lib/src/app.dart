import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/platform/app_windows_backdrop_controller.dart';
import 'shared/widgets/adaptive_action_menu.dart';
import 'shared/windows_app_shell.dart';
import 'theme/app_theme.dart';

class LumaShowcaseApp extends StatefulWidget {
  const LumaShowcaseApp({super.key});

  @override
  State<LumaShowcaseApp> createState() => _LumaShowcaseAppState();
}

class _LumaShowcaseAppState extends State<LumaShowcaseApp>
    with SingleTickerProviderStateMixin {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppShellController _shellController = AppShellController();
  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  ThemeMode _themeMode = ThemeMode.system;

  Color _seedColor = const Color(0xFF6750A4);
  bool _showNavigationTitle = true;

  late final AppWindowsBackdropController _windowsBackdrop;
  Brightness? _lastPlatformBrightness;

  /// The brightness the application is actually showing, which is what the
  /// native material tint must follow. A forced [ThemeMode] can disagree with
  /// the desktop's own preference, so the system value is only consulted in
  /// [ThemeMode.system].
  bool get _effectiveDark {
    switch (_themeMode) {
      case ThemeMode.dark:
        return true;
      case ThemeMode.light:
        return false;
      case ThemeMode.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  @override
  void initState() {
    super.initState();
    _windowsBackdrop = AppWindowsBackdropController(
      vsync: this,
      platform: _windowsBackdropPlatform,
      dark: _effectiveDark,
    )..addListener(_updateWindowsBackdrop);
    unawaited(_windowsBackdrop.initialize());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only ThemeMode.system follows the platform, and only then does the
    // material tint have to be re-armed. Tracking the last value keeps this
    // from re-arming on unrelated dependency changes.
    _windowsBackdrop.setReducedMotion(MediaQuery.disableAnimationsOf(context));
    final brightness = MediaQuery.platformBrightnessOf(context);
    if (_lastPlatformBrightness == brightness) return;
    _lastPlatformBrightness = brightness;
    if (_themeMode == ThemeMode.system) {
      unawaited(_windowsBackdrop.setDark(_effectiveDark));
    }
  }

  void _updateWindowsBackdrop() {
    if (mounted) setState(() {});
  }

  void _setAcrylicMaterialEnabled(bool value) {
    unawaited(_windowsBackdrop.setEnabled(value));
  }

  @override
  void dispose() {
    _windowsBackdrop.removeListener(_updateWindowsBackdrop);
    _windowsBackdrop.dispose();
    unawaited(_windowsBackdropPlatform.dispose());
    super.dispose();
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
        // The root Material surface would otherwise paint the theme's opaque
        // canvas over the native material. Clearing it here is what lets the
        // DWM layer below the client area remain visible.
        color: _windowsBackdrop.nativeActive ? Colors.transparent : null,
        themeMode: _themeMode,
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
            title: 'Flutter Design 控件库',
            closeTopTransientLayer: AppMenuLayer.closeTop,
            onRootEscape: _shellController.handleEscape,
            nativeMaterialVisible: _windowsBackdrop.nativeActive,
            materialAnimation: _windowsBackdrop.progress,
            // The desktop material lives under the client area as a native
            // DWM backdrop, so the shell renders on top of it directly: the
            // only translucent layers are the navigation fill and the
            // Material surface tokens, and every content surface above them
            // stays opaque.
            child: content,
          );
        },
        home: AppShell(
          controller: _shellController,
          themeMode: _themeMode,
          seedColor: _seedColor,
          showNavigationTitle: _showNavigationTitle,
          acrylicMaterialEnabled: _windowsBackdrop.enabled,
          acrylicMaterialAvailable: _windowsBackdrop.supported,
          onAcrylicMaterialChanged: _setAcrylicMaterialEnabled,
          onThemeModeChanged: (value) {
            setState(() => _themeMode = value);
            // The native tint is the app's brightness, so switching themes has
            // to re-arm it; otherwise a light theme keeps the dark material and
            // the window reads as a black filter.
            unawaited(_windowsBackdrop.setDark(_effectiveDark));
          },
          onSeedColorChanged: (value) => setState(() => _seedColor = value),
          onShowNavigationTitleChanged: (value) =>
              setState(() => _showNavigationTitle = value),
        ),
      ),
    );
  }
}

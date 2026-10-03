import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shell.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/widgets/adaptive_action_menu.dart';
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

  /// User preference. Kept separate from [_windowsBackdropEnabled], which only
  /// records whether the native material is actually armed: switching this back
  /// on has to re-arm the material, and the preference has to survive on a
  /// platform that cannot arm it at all.
  bool _acrylicMaterialEnabled = true;

  /// Whether the platform accepted the material.
  bool _windowsBackdropEnabled = false;

  /// Whether this platform can arm the material at all.
  bool _windowsBackdropSupported = false;

  /// The material may only drive Flutter transparency when the user wants it
  /// *and* the native side confirmed it is live. Dropping the theme to
  /// transparent without an armed material exposes an unblurred hole, which is
  /// what made the sidebar and the page background look broken.
  bool get _nativeMaterialVisible =>
      _acrylicMaterialEnabled && _windowsBackdropEnabled;

  Brightness? _lastPlatformBrightness;

  static const int _backdropRegistrationAttempts = 20;
  static const Duration _backdropRegistrationRetryDelay = Duration(
    milliseconds: 75,
  );

  bool get _supportsWindowsBackdrop =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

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
    if (_supportsWindowsBackdrop) {
      _windowsBackdropSubscription = _windowsBackdropPlatform.activeChanges
          .distinct()
          .listen((enabled) {
            // The native side also reports the state it settled on, which can
            // differ from the request when the compositor refuses the material.
            // It never overrides the user's preference: a released material
            // stays released until the switch is turned back on.
            final armed = _acrylicMaterialEnabled && enabled;
            if (!mounted || armed == _windowsBackdropEnabled) return;
            setState(() => _windowsBackdropEnabled = armed);
          });
    }
    _initializeWindowsBackdrop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only ThemeMode.system follows the platform, and only then does the
    // material tint have to be re-armed. Tracking the last value keeps this
    // from re-arming on unrelated dependency changes.
    final brightness = MediaQuery.platformBrightnessOf(context);
    if (_lastPlatformBrightness == brightness) return;
    _lastPlatformBrightness = brightness;
    if (_themeMode == ThemeMode.system) {
      unawaited(_applyBackdropState());
    }
  }

  /// Arms or disarms the native material to match the current preference, and
  /// records what the platform actually did.
  ///
  /// Both the tint and the on/off state have to be pushed: the tint is baked
  /// into the native accent brush, so it does not follow a Flutter-side theme
  /// change on its own, and the material has to be released explicitly when the
  /// user turns it off.
  Future<void> _applyBackdropState() async {
    if (!_supportsWindowsBackdrop || !_windowsBackdropSupported) return;
    try {
      final enabled = await _windowsBackdropPlatform.setEnabled(
        _acrylicMaterialEnabled,
        dark: _effectiveDark,
      );
      if (!mounted) return;
      // `setEnabled(false)` reports true (the call succeeded, the material is
      // simply off), so the armed flag follows the preference as well.
      final armed = _acrylicMaterialEnabled && enabled;
      if (armed != _windowsBackdropEnabled) {
        setState(() => _windowsBackdropEnabled = armed);
      }
    } on MissingPluginException {
      // The runner is not up yet; the initial attempt reports the real state.
    } on PlatformException {
      // Opaque Material surfaces remain the deterministic fallback.
    }
  }

  void _setAcrylicMaterialEnabled(bool value) {
    setState(() => _acrylicMaterialEnabled = value);
    unawaited(_applyBackdropState());
  }

  @override
  void dispose() {
    unawaited(_windowsBackdropSubscription?.cancel());
    unawaited(_windowsBackdropPlatform.dispose());
    super.dispose();
  }

  Future<void> _initializeWindowsBackdrop() async {
    if (!_supportsWindowsBackdrop) return;
    // The Windows runner registers the backdrop channel while the Flutter
    // engine is still starting, so the first frame can race that registration
    // and see a MissingPluginException. Retry briefly; only a definitive
    // platform answer or an exhausted retry budget falls back to opaque.
    for (var attempt = 0; attempt < _backdropRegistrationAttempts; attempt++) {
      if (!mounted) return;
      try {
        if (!await _windowsBackdropPlatform.isSupported()) return;
        _windowsBackdropSupported = true;
        final enabled = await _windowsBackdropPlatform.setEnabled(
          _acrylicMaterialEnabled,
          dark: _effectiveDark,
        );
        if (!mounted) return;
        // The native accent material is the backdrop, and it is armed with the
        // application's own brightness so it matches the Flutter theme. Flutter
        // then drops its root surfaces to transparent so that material shows
        // through -- it never paints a wallpaper copy of its own.
        setState(
          () => _windowsBackdropEnabled = _acrylicMaterialEnabled && enabled,
        );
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
        // The root Material surface would otherwise paint the theme's opaque
        // canvas over the native material. Clearing it here is what lets the
        // DWM layer below the client area remain visible.
        color: _nativeMaterialVisible ? Colors.transparent : null,
        themeMode: _themeMode,
        theme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.light,
          colorScheme: lightDynamic,
          transparentWindow: _nativeMaterialVisible,
          windowsFontFallback:
              !kIsWeb && defaultTargetPlatform == TargetPlatform.windows,
        ),
        darkTheme: AppTheme.create(
          seedColor: _seedColor,
          brightness: Brightness.dark,
          colorScheme: darkDynamic,
          transparentWindow: _nativeMaterialVisible,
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
            nativeMaterialVisible: _nativeMaterialVisible,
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
          acrylicMaterialEnabled: _acrylicMaterialEnabled,
          acrylicMaterialAvailable: _windowsBackdropSupported,
          onAcrylicMaterialChanged: _setAcrylicMaterialEnabled,
          onThemeModeChanged: (value) {
            setState(() => _themeMode = value);
            // The native tint is the app's brightness, so switching themes has
            // to re-arm it; otherwise a light theme keeps the dark material and
            // the window reads as a black filter.
            unawaited(_applyBackdropState());
          },
          onSeedColorChanged: (value) => setState(() => _seedColor = value),
          onShowNavigationTitleChanged: (value) =>
              setState(() => _showNavigationTitle = value),
        ),
      ),
    );
  }
}

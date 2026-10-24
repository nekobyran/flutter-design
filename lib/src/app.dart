import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'runtime/flutter_web_faststart_runtime.dart';
import 'shared/platform/app_platform_profile.dart';
import 'shared/platform/app_text_scale_preferences.dart';
import 'shared/widgets/app_text_scale.dart';
import 'shared/platform/app_web_showcase_server.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/platform/app_windows_backdrop_controller.dart';
import 'shared/widgets/adaptive_action_menu.dart';
import 'shared/widgets/app_liquid_glass_bottom_bar.dart';
import 'shared/widgets/app_toast.dart';
import 'shared/windows_app_shell.dart';
import 'theme/app_theme.dart';

/// Start the complete package-owned showcase with native setup and preferences.
Future<void> runFlutterDesignShowcase() async {
  final preferences = AppTextScalePreferences();
  await runFlutterDesignFastStartApp(
    app: FlutterDesignShowcaseApp._prepared(preferences),
    nativeSetup: () => AppWebShowcaseServer.start(),
    initialize: () async {
      if (AppPlatformProfile.usesDesktopLayout(
        platform: defaultTargetPlatform,
      )) {
        await preferences.load();
      }
    },
  );
}

/// The showcase is a public core consumer, embeddable in other Flutter hosts.
class FlutterDesignShowcaseApp extends StatefulWidget {
  const FlutterDesignShowcaseApp({super.key, this.textPreferences})
    : _ownsPreferences = textPreferences == null;

  const FlutterDesignShowcaseApp._prepared(this.textPreferences)
    : _ownsPreferences = true;

  final AppTextScalePreferences? textPreferences;
  final bool _ownsPreferences;

  @override
  State<FlutterDesignShowcaseApp> createState() =>
      _FlutterDesignShowcaseAppState();
}

class _FlutterDesignShowcaseAppState extends State<FlutterDesignShowcaseApp>
    with SingleTickerProviderStateMixin {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppShellController _shellController = AppShellController();
  final AppToastController _toastController = AppToastController();
  late final AppLifecycleListener _appLifecycleListener;
  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  ThemeMode _themeMode = ThemeMode.system;

  Color _seedColor = const Color(0xFF6750A4);
  bool _showNavigationTitle = true;
  late final AppTextScalePreferences _textPreferences;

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
    _textPreferences = widget.textPreferences ?? AppTextScalePreferences();
    _textPreferences.addListener(_updateTextScale);
    _appLifecycleListener = AppLifecycleListener(
      onExitRequested: () async {
        await AppWebShowcaseServer.stop();
        return AppExitResponse.exit;
      },
    );
    _windowsBackdrop = AppWindowsBackdropController(
      vsync: this,
      platform: _windowsBackdropPlatform,
      dark: _effectiveDark,
    )..addListener(_updateWindowsBackdrop);
    unawaited(_windowsBackdrop.initialize());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(AppLiquidGlassPage.prewarm());
    });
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

  void _updateTextScale() => setState(() {});

  void _setAcrylicMaterialEnabled(bool value) {
    unawaited(_windowsBackdrop.setEnabled(value));
  }

  @override
  void dispose() {
    _textPreferences.removeListener(_updateTextScale);
    if (widget._ownsPreferences) _textPreferences.dispose();
    _appLifecycleListener.dispose();
    _toastController.dispose();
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
          return AppTextScale(
            scale:
                AppPlatformProfile.usesDesktopLayout(
                  platform: defaultTargetPlatform,
                )
                ? _textPreferences.scale
                : 1,
            child: AppToastScope(
              controller: _toastController,
              child: AppWindowsShell(
                navigatorKey: _navigatorKey,
                title: 'Flutter Design 控件库',
                closeTopTransientLayer: AppMenuLayer.closeTop,
                onRootEscape: _shellController.handleEscape,
                nativeMaterialVisible: _windowsBackdrop.nativeActive,
                materialAnimation: _windowsBackdrop.progress,
                // The desktop material lives under the client area as a native
                // DWM backdrop, so the shell renders on top of it directly: the
                // navigation and primary workspaces follow the native material;
                // secondary panes, context surfaces and controls stay opaque.
                //
                // The toast host stays inside the shell so it inherits the
                // WindowChrome caption inset: a top-right toast has to clear the
                // custom caption instead of covering it. The scope stays outside
                // the shell, above the Navigator, so every route shares one
                // feedback controller.
                child: AppToastHost(
                  controller: _toastController,
                  child: content,
                ),
              ),
            ),
          );
        },
        home: AppShell(
          textPreferences: _textPreferences,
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

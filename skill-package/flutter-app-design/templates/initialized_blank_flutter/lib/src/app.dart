import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'pages/home/home_page.dart';
import 'shared/platform/app_web_showcase_server.dart';
import 'shared/platform/app_windows_backdrop_controller.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
import 'shared/widgets/app_toast.dart';
import 'shared/windows_app_shell.dart';
import 'shared/platform/app_platform_profile.dart';
import 'shared/platform/app_text_scale_preferences.dart';
import 'shared/widgets/app_text_scale.dart';
import 'theme/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key, this.textPreferences});

  final AppTextScalePreferences? textPreferences;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with SingleTickerProviderStateMixin {
  static const _title = 'Flutter App';
  static const _seedColor = Color(0xFF6750A4);
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  final AppToastController _toastController = AppToastController();
  late final AppLifecycleListener _appLifecycleListener;
  late final AppWindowsBackdropController _windowsBackdrop;
  late final AppTextScalePreferences _textPreferences;

  @override
  void initState() {
    super.initState();
    _textPreferences = widget.textPreferences ?? AppTextScalePreferences();
    _textPreferences.addListener(_updateTextScale);
    // The local Web showcase server is owned by the process, so the exit
    // request releases the loopback listener before the app closes.
    _appLifecycleListener = AppLifecycleListener(
      onExitRequested: () async {
        await AppWebShowcaseServer.stop();
        return AppExitResponse.exit;
      },
    );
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
    _textPreferences.removeListener(_updateTextScale);
    if (widget.textPreferences == null) _textPreferences.dispose();
    _appLifecycleListener.dispose();
    _toastController.dispose();
    _windowsBackdrop.removeListener(_updateWindowsBackdrop);
    _windowsBackdrop.dispose();
    unawaited(_windowsBackdropPlatform.dispose());
    super.dispose();
  }

  void _updateWindowsBackdrop() {
    if (mounted) setState(() {});
  }

  void _updateTextScale() => setState(() {});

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
          // The feedback scope sits above the Navigator so every route shares
          // one controller, while the host stays inside the shell to inherit
          // the WindowChrome caption inset.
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
                title: _title,
                closeTopTransientLayer: () => false,
                // One window root owns the live native material across every
                // page.
                nativeMaterialVisible: _windowsBackdrop.nativeActive,
                materialAnimation: _windowsBackdrop.progress,
                child: AppToastHost(
                  controller: _toastController,
                  child: content,
                ),
              ),
            ),
          );
        },
        home: const HomePage(),
      ),
    );
  }
}

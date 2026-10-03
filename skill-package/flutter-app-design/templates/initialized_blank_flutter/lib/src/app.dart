import 'package:dynamic_color/dynamic_color.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'shared/platform/app_windows_backdrop_platform.dart';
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

  final MethodChannelAppWindowsBackdropPlatform _windowsBackdropPlatform =
      MethodChannelAppWindowsBackdropPlatform();
  StreamSubscription<bool>? _windowsBackdropSubscription;
  bool _windowsBackdropEnabled = false;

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
        final enabled = await _windowsBackdropPlatform.setEnabled(
          true,
          dark:
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark,
        );
        if (!mounted || !enabled) return;
        setState(() {
          _windowsBackdropEnabled = true;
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
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp(
        navigatorKey: _navigatorKey,
        title: _title,
        debugShowCheckedModeBanner: false,
        color: _windowsBackdropEnabled ? Colors.transparent : null,
        themeMode: ThemeMode.system,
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
            title: _title,
            closeTopTransientLayer: () => false,
            // One window root owns the live native material across every page.
            nativeMaterialVisible: _windowsBackdropEnabled,
            child: content,
          );
        },
        home: const HomePage(),
      ),
    );
  }
}

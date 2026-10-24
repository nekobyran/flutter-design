import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Runs a Flutter app with Web startup work kept off the first-frame path.
///
/// On Web, [app] is mounted immediately and [initialize] starts only after the
/// first Flutter frame has been submitted. This prevents local storage, network
/// setup, session restore, and other asynchronous initialization from competing
/// with the first render.
///
/// On non-Web platforms, [nativeSetup] and [initialize] keep the traditional
/// pre-[runApp] ordering so existing native startup semantics are preserved.
Future<void> runFlutterDesignFastStartApp({
  required Widget app,
  Future<void> Function()? initialize,
  Future<void> Function()? nativeSetup,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    runApp(app);
    if (initialize != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(initialize());
      });
    }
    return;
  }

  if (nativeSetup != null) {
    await nativeSetup();
  }
  if (initialize != null) {
    await initialize();
  }
  runApp(app);
}

import 'package:flutter/services.dart';

import 'src/app.dart';
import 'src/runtime/flutter_web_faststart_runtime.dart';
import 'src/shared/platform/app_web_showcase_server.dart';

Future<void> main() async {
  // The shared runtime owns the startup policy: Web mounts the app on the first
  // frame and never waits on native setup, while native keeps the pre-runApp
  // ordering -- edge-to-edge first, then the local Web showcase server that
  // AppWebShowcaseServer.stop releases on exit.
  await runFlutterDesignFastStartApp(
    app: const App(),
    nativeSetup: () async {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await AppWebShowcaseServer.start();
    },
  );
}

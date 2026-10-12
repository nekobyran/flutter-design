import 'src/app.dart';
import 'src/runtime/flutter_web_faststart_runtime.dart';
import 'src/shared/platform/app_web_showcase_server.dart';

Future<void> main() async {
  await runFlutterDesignFastStartApp(
    app: const LumaShowcaseApp(),
    nativeSetup: () => AppWebShowcaseServer.start(),
  );
}

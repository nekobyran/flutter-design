import 'package:integration_test/integration_test_driver.dart';

/// Integration driver for the AppWebPage Windows Profile test suite.
///
/// Collects performance metrics, timing summaries, and assertion data,
/// writing the resulting payload to `build/web_page_native_windows.json`.
Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 5),
  responseDataCallback: (data) => writeResponseData(
    data,
    testOutputFilename: 'web_page_native_windows',
  ),
);

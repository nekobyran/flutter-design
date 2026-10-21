import 'package:integration_test/integration_test_driver.dart';

/// Writes both visits' named FrameTiming summaries into one comparison file.
Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 4),
  responseDataCallback: (data) => writeResponseData(
    data,
    testOutputFilename: 'glass_navigation_performance_windows',
  ),
);

import 'package:flutter/foundation.dart';

/// Web counterpart for [AppWebShowcaseServer].
///
/// A browser already owns the page lifecycle, so there is no local static
/// server to start there.
abstract final class AppWebShowcaseServer {
  static final ValueNotifier<Uri?> address = ValueNotifier<Uri?>(null);

  static Future<void> start({
    int preferredPort = 18765,
    Object? webRoot,
  }) async {}

  static Future<void> stop() async {}
}

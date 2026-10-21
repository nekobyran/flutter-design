import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

Future<void> ensurePlatformWebSupportLoaded() async {}

Future<String?> checkPlatformWebViewAvailability() async {
  if (InAppWebViewPlatform.instance == null) {
    return '当前环境未初始化 WebView 平台实现。';
  }
  if (defaultTargetPlatform == TargetPlatform.linux) {
    return '当前平台 (Linux) 不受内置浏览器组件支持。';
  }
  if (defaultTargetPlatform == TargetPlatform.windows) {
    try {
      final version = await WebViewEnvironment.getAvailableVersion();
      if (version == null || version.isEmpty) {
        return '未检测到 Microsoft Edge WebView2 运行时，无法加载网页。请安装 WebView2 Runtime 后重试。';
      }
    } catch (e) {
      return '检查 WebView2 运行时失败: $e';
    }
  }
  return null;
}

bool isPlatformSupported() {
  return defaultTargetPlatform != TargetPlatform.linux;
}

Future<void> openPlatformSystemBrowser(Uri url) async {
  await InAppBrowser.openWithSystemBrowser(url: WebUri.uri(url));
}

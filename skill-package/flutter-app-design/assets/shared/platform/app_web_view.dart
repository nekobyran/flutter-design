import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../../package/app_tabbed_workspace.dart';
import '../../package/app_web_page_controller.dart';
import 'app_web_view_stub.dart'
    if (dart.library.js_interop) 'app_web_view_web.dart'
    if (dart.library.io) 'app_web_view_io.dart';

/// Opens the given [url] in the system external browser.
Future<void> openAppWebUrlInSystemBrowser(Uri url) =>
    openPlatformSystemBrowser(url);

/// Builder signature for creating an [AppWebView] or injecting a mock webview in tests.
typedef AppWebViewBuilder =
    Widget Function(
      BuildContext context,
      AppWorkspaceTab<AppWebTabState> tab,
      AppWebPageController controller,
    );

/// Standard cross-platform WebView adapter for `AppWebPage`.
///
/// Backed by Microsoft Edge WebView2 on Windows, System WebView on Android,
/// and iframe on Web with on-demand `web_support.js` injection.
class AppWebView extends StatefulWidget {
  const AppWebView({super.key, required this.tab, required this.controller});

  final AppWorkspaceTab<AppWebTabState> tab;
  final AppWebPageController controller;

  @override
  State<AppWebView> createState() => _AppWebViewState();
}

class _AppWebViewState extends State<AppWebView> {
  String? _platformError;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initPlatform();
  }

  Future<void> _initPlatform() async {
    try {
      await ensurePlatformWebSupportLoaded();
      final error = await checkPlatformWebViewAvailability();
      if (mounted) {
        setState(() {
          _platformError = error;
          _initialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _platformError = '初始化 Web 支持失败: $e';
          _initialized = true;
        });
      }
    }
  }

  Future<void> _updateHistory(InAppWebViewController controller) async {
    final state = widget.tab.source;
    if (state.isDisposed) return;
    try {
      final canBack = await controller.canGoBack();
      final canForward = await controller.canGoForward();
      if (!state.isDisposed) {
        state.updateHistory(canGoBack: canBack, canGoForward: canForward);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (!_initialized) {
      return ColoredBox(
        color: colors.surface,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_platformError != null) {
      return ColoredBox(
        color: colors.surface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 48, color: colors.error),
                const SizedBox(height: 16),
                Text(
                  _platformError!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () {
                    setState(() {
                      _initialized = false;
                    });
                    _initPlatform();
                  },
                  child: const Text('重试'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final state = widget.tab.source;

    return ColoredBox(
      color: colors.surface,
      child: InAppWebView(
        key: ValueKey(widget.tab.identity.value),
        initialUrlRequest: URLRequest(url: WebUri.uri(state.url)),
        initialSettings: InAppWebViewSettings(
          javaScriptEnabled: true,
          supportMultipleWindows: true,
          transparentBackground: false,
        ),
        onWebViewCreated: (controller) {
          if (state.isDisposed) return;
          state.attachHandle(_InAppWebViewHandle(controller));
        },
        onLoadStart: (controller, url) {
          if (state.isDisposed) return;
          if (url != null) {
            state.markLoadStart(url.uriValue);
          }
          _updateHistory(controller);
        },
        onLoadStop: (controller, url) async {
          if (state.isDisposed) return;
          state.markLoadStop(url?.uriValue);
          _updateHistory(controller);
          try {
            final favicons = await controller.getFavicons();
            if (!state.isDisposed && favicons.isNotEmpty) {
              Favicon? best;
              for (final f in favicons) {
                final path = f.url.uriValue.path.toLowerCase();
                if (path.endsWith('.svg') ||
                    path.endsWith('.png') ||
                    path.endsWith('.ico') ||
                    path.endsWith('.jpg') ||
                    path.endsWith('.jpeg')) {
                  best = f;
                  break;
                }
              }
              best ??= favicons.first;
              state.updateFavicon(best.url.uriValue);
            }
          } catch (_) {}
        },
        onProgressChanged: (controller, progress) {
          if (state.isDisposed) return;
          state.updateProgress(progress / 100.0);
        },
        onTitleChanged: (controller, title) {
          if (state.isDisposed) return;
          if (title != null && title.isNotEmpty) {
            state.updateTitle(title);
          }
        },
        onReceivedTouchIconUrl: (controller, url, precomposed) {
          if (state.isDisposed) return;
          state.updateFavicon(url.uriValue);
        },
        onReceivedError: (controller, request, error) {
          if (state.isDisposed) return;
          if (request.isForMainFrame == true) {
            state.setError(error.description);
          }
        },
        onReceivedHttpError: (controller, request, errorResponse) {
          if (state.isDisposed) return;
          final statusCode = errorResponse.statusCode;
          if (request.isForMainFrame == true &&
              statusCode != null &&
              statusCode >= 400) {
            state.setError(
              'HTTP $statusCode ${errorResponse.reasonPhrase ?? ''}'.trim(),
            );
          }
        },
        onCreateWindow: (controller, createWindowAction) async {
          if (state.isDisposed) return false;
          final newUrl = createWindowAction.request.url?.uriValue;
          if (newUrl != null) {
            widget.controller.openNewTab(url: newUrl);
          }
          return false;
        },
        onUpdateVisitedHistory: (controller, url, isReload) {
          if (state.isDisposed) return;
          if (url != null) {
            state.updateUrl(url.uriValue);
          }
          _updateHistory(controller);
        },
      ),
    );
  }

  @override
  void dispose() {
    widget.tab.source.detachHandle();
    super.dispose();
  }
}

final class _InAppWebViewHandle implements AppWebViewControllerHandle {
  _InAppWebViewHandle(this._controller);

  final InAppWebViewController _controller;

  @override
  Future<void> goBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    }
  }

  @override
  Future<void> goForward() async {
    if (await _controller.canGoForward()) {
      await _controller.goForward();
    }
  }

  @override
  Future<void> reload() async {
    await _controller.reload();
  }

  @override
  Future<void> loadUrl(Uri url) async {
    await _controller.loadUrl(urlRequest: URLRequest(url: WebUri.uri(url)));
  }

  @override
  Future<bool> canGoBack() => _controller.canGoBack();

  @override
  Future<bool> canGoForward() => _controller.canGoForward();
}

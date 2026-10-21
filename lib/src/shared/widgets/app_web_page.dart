import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../package/app_tabbed_workspace.dart';
import '../../package/app_web_page_controller.dart';
import '../../theme/app_ui_tokens.dart';
import '../platform/app_web_view.dart';
import 'adaptive_action_menu.dart';
import 'app_acrylic_material.dart';
import 'app_workspace_tab_bar.dart';

/// Standard cross-platform web browser page.
///
/// Adapts dynamically between desktop and mobile layouts:
/// - Desktop: top tab bar managed by [AppWorkspaceTabBar], address bar with
///   history, home, refresh, favorites, and adaptive action menu below.
/// - Mobile: top bar with navigation controls, favicon, title, bookmark and menu;
///   bottom URL address bar; responsive against 320dp narrow viewports.
class AppWebPage extends StatefulWidget {
  const AppWebPage({
    super.key,
    this.controller,
    this.homeUrl,
    this.webViewBuilder,
  });

  final AppWebPageController? controller;
  final Uri? homeUrl;
  final AppWebViewBuilder? webViewBuilder;

  @override
  State<AppWebPage> createState() => _AppWebPageState();
}

class _AppWebPageState extends State<AppWebPage> {
  late AppWebPageController _controller;
  late bool _ownsController;
  late final TextEditingController _addressTextController;
  final FocusNode _addressFocusNode = FocusNode();
  AppWorkspaceTabIdentity? _addressTabIdentity;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = AppWebPageController(homeUrl: widget.homeUrl);
      _ownsController = true;
    }

    _addressTextController = TextEditingController(
      text: _controller.currentUrl?.toString() ?? '',
    );
    _addressTabIdentity = _controller.activeTab?.identity;
    _addressFocusNode.addListener(_onAddressFocusChanged);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppWebPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _controller.removeListener(_onControllerChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _controller =
          widget.controller ?? AppWebPageController(homeUrl: widget.homeUrl);
      _ownsController = widget.controller == null;
      _controller.addListener(_onControllerChanged);
      _addressTabIdentity = _controller.activeTab?.identity;
      _syncAddressText();
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    final tabChanged = _addressTabIdentity != _controller.activeTab?.identity;
    if (tabChanged) {
      _addressTabIdentity = _controller.activeTab?.identity;
      _addressFocusNode.unfocus();
    }
    if (tabChanged || !_addressFocusNode.hasFocus) {
      _syncAddressText();
    }
    setState(() {});
  }

  void _onAddressFocusChanged() {
    if (!_addressFocusNode.hasFocus) _syncAddressText();
  }

  Color _navigationFill(BuildContext context) => AppAcrylicMaterial.windowFill(
    context,
    Theme.of(context).colorScheme.surface,
  );

  void _syncAddressText() {
    final urlStr = _controller.currentUrl?.toString() ?? '';
    if (_addressTextController.text != urlStr) {
      _addressTextController.text = urlStr;
    }
  }

  void _submitAddress(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;

    final parsed = Uri.tryParse(
      trimmed.contains('://') || trimmed.startsWith('about:')
          ? trimmed
          : 'https://$trimmed',
    );

    if (parsed != null) {
      _controller.loadUrl(parsed);
    }
    _addressFocusNode.unfocus();
  }

  Future<void> _handlePop() async {
    if (_controller.canGoBack) {
      await _controller.goBack();
    } else {
      if (mounted) {
        Navigator.of(context).maybePop();
      }
    }
  }

  List<AppActionMenuEntry> _buildMenuEntries() {
    return [
      AppActionMenuItem(
        label: '新建标签',
        icon: Icons.add,
        onPressed: () => _controller.openNewTab(),
      ),
      AppActionMenuItem(
        label: '复制链接',
        icon: Icons.copy,
        onPressed: () {
          final url = _controller.currentUrl;
          if (url != null) {
            Clipboard.setData(ClipboardData(text: url.toString()));
          }
        },
      ),
      AppActionMenuItem(
        label: '在浏览器中打开',
        icon: Icons.open_in_browser,
        onPressed: () {
          final url = _controller.currentUrl;
          if (url != null) {
            unawaited(openAppWebUrlInSystemBrowser(url));
          }
        },
      ),
      const AppActionMenuDivider(),
      AppActionMenuItem(
        label: '关闭当前标签',
        icon: Icons.close,
        onPressed: () => _controller.requestCloseActiveTab(),
      ),
      AppActionMenuItem(
        label: '退出页面',
        icon: Icons.exit_to_app,
        onPressed: Navigator.of(context).canPop()
            ? () => Navigator.of(context).pop()
            : null,
      ),
    ];
  }

  Widget _buildWebViewStack() {
    final tabs = _controller.tabs;

    if (tabs.isEmpty) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: const Center(child: Text('无打开的标签页')),
      );
    }

    // Keep the keyed tab roots directly under the multi-child render element.
    // IndexedStack adds positional Visibility wrappers, which replace native
    // views when the tab order changes even if their inner roots have keys.
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final tab in tabs)
          Offstage(
            key: ValueKey((_controller, tab.identity)),
            offstage: tab.identity != _controller.activeTab?.identity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.webViewBuilder != null
                    ? widget.webViewBuilder!(context, tab, _controller)
                    : AppWebView(tab: tab, controller: _controller),
                if (tab.source.errorMessage case final error?)
                  Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline),
                            const SizedBox(height: 12),
                            Text(error, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => _controller.reload(),
                              child: const Text('重新加载'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFavicon(Uri? faviconUri, ColorScheme colors) {
    if (faviconUri != null) {
      if (faviconUri.path.toLowerCase().endsWith('.svg')) {
        return SvgPicture.network(
          faviconUri.toString(),
          width: 16,
          height: 16,
          errorBuilder: (_, _, _) =>
              Icon(Icons.public, size: 16, color: colors.onSurfaceVariant),
        );
      }
      return Image.network(
        faviconUri.toString(),
        width: 16,
        height: 16,
        errorBuilder: (context, error, stackTrace) =>
            Icon(Icons.public, size: 16, color: colors.onSurfaceVariant),
      );
    }
    return Icon(Icons.public, size: 16, color: colors.onSurfaceVariant);
  }

  Widget _buildMobileTopBar(BuildContext context, BoxConstraints constraints) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canPopRoute = Navigator.of(context).canPop();
    final canBack = _controller.canGoBack || canPopRoute;

    final leftButtons = <Widget>[
      IconButton(
        icon: const Icon(Icons.arrow_back, size: 20),
        tooltip: '后退',
        onPressed: canBack ? _handlePop : null,
      ),
      IconButton(
        icon: const Icon(Icons.arrow_forward, size: 20),
        tooltip: '前进',
        onPressed: _controller.canGoForward
            ? () => _controller.goForward()
            : null,
      ),
      IconButton(
        icon: const Icon(Icons.home_outlined, size: 20),
        tooltip: '主页',
        onPressed: () => _controller.goHome(),
      ),
      IconButton(
        icon: const Icon(Icons.refresh, size: 20),
        tooltip: '刷新',
        onPressed: () => _controller.reload(),
      ),
    ];

    final rightButtons = <Widget>[
      IconButton(
        icon: Icon(
          _controller.isFavorite ? Icons.star : Icons.star_border,
          size: 20,
          color: _controller.isFavorite ? colors.primary : null,
        ),
        tooltip: '收藏',
        onPressed: () => _controller.toggleFavorite(),
      ),
      AppAdaptiveActionMenu(
        entries: _buildMenuEntries(),
        builder: (ctx, showMenu) => IconButton(
          icon: const Icon(Icons.more_vert, size: 20),
          tooltip: '更多',
          onPressed: showMenu,
        ),
      ),
    ];

    // When viewport is narrow (< 380dp), use two compact rows to prevent overflow.
    final isNarrow = constraints.maxWidth < 380;

    if (isNarrow) {
      return Material(
        color: _navigationFill(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  _buildFavicon(_controller.activeTabState?.faviconUri, colors),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _controller.currentTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ...rightButtons,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: leftButtons,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: _navigationFill(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            ...leftButtons,
            const SizedBox(width: 4),
            _buildFavicon(_controller.activeTabState?.faviconUri, colors),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _controller.currentTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ...rightButtons,
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBottomBar(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: _navigationFill(context),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: TextField(
              controller: _addressTextController,
              focusNode: _addressFocusNode,
              textInputAction: TextInputAction.go,
              onSubmitted: _submitAddress,
              style: theme.textTheme.bodyMedium,
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                hintText: '输入网址',
                prefixIcon: const Icon(Icons.search, size: 18),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopNavBar(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canPopRoute = Navigator.of(context).canPop();
    final canBack = _controller.canGoBack || canPopRoute;

    return Material(
      color: _navigationFill(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppWorkspaceTabBar<AppWebTabState>(
            controller: _controller.workspaceController,
            onNewTab: () => _controller.openNewTab(),
            iconBuilder: (ctx, tab) =>
                _buildFavicon(tab.source.faviconUri, colors),
            titleBuilder: (tab) => tab.source.title.isNotEmpty
                ? tab.source.title
                : (tab.title.isNotEmpty ? tab.title : '新标签页'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, size: 20),
                  tooltip: '后退',
                  onPressed: canBack ? _handlePop : null,
                ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward, size: 20),
                  tooltip: '前进',
                  onPressed: _controller.canGoForward
                      ? () => _controller.goForward()
                      : null,
                ),
                IconButton(
                  icon: const Icon(Icons.home_outlined, size: 20),
                  tooltip: '主页',
                  onPressed: () => _controller.goHome(),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  tooltip: '刷新',
                  onPressed: () => _controller.reload(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 32),
                    child: TextField(
                      controller: _addressTextController,
                      focusNode: _addressFocusNode,
                      textInputAction: TextInputAction.go,
                      onSubmitted: _submitAddress,
                      style: theme.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: _buildFavicon(
                            _controller.activeTabState?.faviconUri,
                            colors,
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 16,
                        ),
                        hintText: '输入网址',
                        filled: true,
                        fillColor: colors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(19),
                          borderSide: BorderSide(
                            color: colors.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    _controller.isFavorite ? Icons.star : Icons.star_border,
                    size: 20,
                    color: _controller.isFavorite ? colors.primary : null,
                  ),
                  tooltip: '收藏',
                  onPressed: () => _controller.toggleFavorite(),
                ),
                AppAdaptiveActionMenu(
                  entries: _buildMenuEntries(),
                  builder: (ctx, showMenu) => IconButton(
                    icon: const Icon(Icons.more_vert, size: 20),
                    tooltip: '更多',
                    onPressed: showMenu,
                  ),
                ),
              ],
            ),
          ),
          if (_controller.isLoading)
            LinearProgressIndicator(
              value: _controller.progress > 0 ? _controller.progress : null,
              minHeight: 2,
            )
          else
            const SizedBox(height: 2),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppUiTokens.usesDesktopLayout(context);

    return PopScope(
      canPop: !_controller.canGoBack,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _controller.canGoBack) {
          unawaited(_controller.goBack());
        }
      },
      child: Scaffold(
        backgroundColor: AppAcrylicMaterial.windowFill(
          context,
          Theme.of(context).colorScheme.surface,
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
              children: [
                SafeArea(
                  bottom: false,
                  child: isDesktop
                      ? _buildDesktopNavBar(context)
                      : _buildMobileTopBar(context, constraints),
                ),
                if (!isDesktop && _controller.isLoading)
                  LinearProgressIndicator(
                    value: _controller.progress > 0
                        ? _controller.progress
                        : null,
                    minHeight: 2,
                  )
                else
                  SizedBox(height: isDesktop ? 0 : 2),
                Expanded(
                  key: const ValueKey('app-web-content'),
                  child: _buildWebViewStack(),
                ),
                if (!isDesktop) _buildMobileBottomBar(context),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _addressTextController.dispose();
    _addressFocusNode.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }
}

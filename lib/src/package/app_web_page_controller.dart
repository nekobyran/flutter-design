import 'dart:async';

import 'package:flutter/foundation.dart';

import 'app_detachable_session.dart';
import 'app_tabbed_workspace.dart';

/// Handle for commanding the underlying web engine of a single tab.
abstract interface class AppWebViewControllerHandle {
  Future<void> goBack();
  Future<void> goForward();
  Future<void> reload();
  Future<void> loadUrl(Uri url);
  Future<bool> canGoBack();
  Future<bool> canGoForward();
}

/// Per-tab state and metadata for a web session inside `AppWebPage`.
final class AppWebTabState extends ChangeNotifier {
  AppWebTabState({
    required this.tabIdentity,
    required this.sessionIdentity,
    required Uri initialUrl,
    String initialTitle = '新标签页',
  }) : _url = initialUrl,
       _title = initialTitle;

  final AppWorkspaceTabIdentity tabIdentity;
  final AppSessionIdentity sessionIdentity;

  Uri _url;
  String _title;
  Uri? _faviconUri;
  bool _isLoading = false;
  double _progress = 0.0;
  bool _canGoBack = false;
  bool _canGoForward = false;
  String? _errorMessage;
  AppWebViewControllerHandle? _handle;
  bool _isDisposed = false;

  Uri get url => _url;
  String get title => _title;
  Uri? get faviconUri => _faviconUri;
  bool get isLoading => _isLoading;
  double get progress => _progress;
  bool get canGoBack => _canGoBack;
  bool get canGoForward => _canGoForward;
  String? get errorMessage => _errorMessage;
  AppWebViewControllerHandle? get handle => _handle;
  bool get isDisposed => _isDisposed;

  void attachHandle(AppWebViewControllerHandle handle) {
    if (_isDisposed) return;
    _handle = handle;
  }

  void detachHandle() {
    _handle = null;
  }

  void markLoadStart(Uri url) {
    if (_isDisposed) return;
    _url = url;
    _isLoading = true;
    _progress = 0.0;
    _faviconUri = null;
    _errorMessage = null;
    notifyListeners();
  }

  void markLoadStop(Uri? url) {
    if (_isDisposed) return;
    if (url != null) {
      _url = url;
    }
    _isLoading = false;
    _progress = 1.0;
    notifyListeners();
  }

  void updateUrl(Uri newUrl) {
    if (_isDisposed) return;
    if (_url != newUrl) {
      _url = newUrl;
      notifyListeners();
    }
  }

  void updateTitle(String newTitle) {
    if (_isDisposed) return;
    if (_title != newTitle) {
      _title = newTitle;
      notifyListeners();
    }
  }

  void updateFavicon(Uri? newFaviconUri) {
    if (_isDisposed) return;
    if (_faviconUri != newFaviconUri) {
      _faviconUri = newFaviconUri;
      notifyListeners();
    }
  }

  void updateProgress(double newProgress) {
    if (_isDisposed) return;
    final clamped = newProgress.clamp(0.0, 1.0);
    if (_progress != clamped) {
      _progress = clamped;
      notifyListeners();
    }
  }

  void updateHistory({required bool canGoBack, required bool canGoForward}) {
    if (_isDisposed) return;
    if (_canGoBack != canGoBack || _canGoForward != canGoForward) {
      _canGoBack = canGoBack;
      _canGoForward = canGoForward;
      notifyListeners();
    }
  }

  void setError(String message) {
    if (_isDisposed) return;
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
  }

  void clearError() {
    if (_isDisposed) return;
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> goBack() async {
    if (_isDisposed) return;
    try {
      await _handle?.goBack();
    } catch (e) {
      if (!_isDisposed) {
        setError('后退失败: $e');
      }
    }
  }

  Future<void> goForward() async {
    if (_isDisposed) return;
    try {
      await _handle?.goForward();
    } catch (e) {
      if (!_isDisposed) {
        setError('前进失败: $e');
      }
    }
  }

  Future<void> reload() async {
    if (_isDisposed) return;
    try {
      await _handle?.reload();
    } catch (e) {
      if (!_isDisposed) {
        setError('重新加载失败: $e');
      }
    }
  }

  Future<void> loadUrl(Uri url) async {
    if (_isDisposed) return;
    _url = url;
    _errorMessage = null;
    notifyListeners();
    if (_isDisposed) return;
    try {
      await _handle?.loadUrl(url);
    } catch (e) {
      if (!_isDisposed) {
        setError('加载失败: $e');
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _handle = null;
    super.dispose();
  }
}

/// Top-level controller managing multi-tab web browsing sessions.
///
/// Delegates workspace tab operations to an internal [AppTabbedWorkspaceController],
/// coordinating tab selection, addition, reordering, closing, and navigation.
class AppWebPageController extends ChangeNotifier {
  AppWebPageController({
    Uri? homeUrl,
    Set<Uri>? initialFavorites,
    this.onFavoriteChanged,
    List<Uri>? initialUrls,
  }) : homeUrl = homeUrl ?? Uri.parse('https://example.org'),
       _favorites = initialFavorites != null
           ? Set<Uri>.from(initialFavorites)
           : <Uri>{} {
    _workspaceController = AppTabbedWorkspaceController<AppWebTabState>(
      sourceDisposer: (tabState) {
        tabState.removeListener(_onTabSourceChanged);
        tabState.dispose();
      },
    );
    _workspaceController.addListener(_onWorkspaceChanged);

    if (initialUrls != null && initialUrls.isNotEmpty) {
      for (var i = 0; i < initialUrls.length; i++) {
        openNewTab(url: initialUrls[i], select: i == 0);
      }
    } else {
      openNewTab(url: this.homeUrl);
    }
  }

  final Uri homeUrl;
  final Set<Uri> _favorites;
  final void Function(Uri url, bool isFavorite)? onFavoriteChanged;

  late final AppTabbedWorkspaceController<AppWebTabState> _workspaceController;
  int _nextIdentity = 1;
  bool _isDisposed = false;

  AppTabbedWorkspaceController<AppWebTabState> get workspaceController =>
      _workspaceController;

  List<AppWorkspaceTab<AppWebTabState>> get tabs => _workspaceController.tabs;

  AppWorkspaceTab<AppWebTabState>? get activeTab =>
      _workspaceController.selectedTab;

  AppWebTabState? get activeTabState => activeTab?.source;

  Uri? get currentUrl => activeTabState?.url;

  String get currentTitle => activeTabState?.title.isNotEmpty == true
      ? activeTabState!.title
      : (activeTab?.title ?? '新标签页');

  bool get canGoBack => activeTabState?.canGoBack ?? false;

  bool get canGoForward => activeTabState?.canGoForward ?? false;

  bool get isLoading => activeTabState?.isLoading ?? false;

  double get progress => activeTabState?.progress ?? 0.0;

  bool get isFavorite {
    final url = currentUrl;
    if (url == null) return false;
    return _favorites.contains(url);
  }

  bool isFavoriteFor(Uri url) => _favorites.contains(url);

  AppWorkspaceTab<AppWebTabState> openNewTab({
    Uri? url,
    String? title,
    bool select = true,
  }) {
    if (_isDisposed) {
      throw StateError('AppWebPageController has been disposed.');
    }
    final targetUrl = url ?? homeUrl;
    final idNum = _nextIdentity++;
    final tabIdentity = AppWorkspaceTabIdentity('web_tab_$idNum');
    final sessionIdentity = AppSessionIdentity('web_session_$idNum');
    final resolvedTitle = title ?? '新标签页';

    final state = AppWebTabState(
      tabIdentity: tabIdentity,
      sessionIdentity: sessionIdentity,
      initialUrl: targetUrl,
      initialTitle: resolvedTitle,
    );
    state.addListener(_onTabSourceChanged);

    final result = _workspaceController.openTab(
      tabIdentity: tabIdentity,
      sessionIdentity: sessionIdentity,
      title: resolvedTitle,
      sourceId: 'web_tab_source_$idNum',
      source: state,
      select: select,
    );

    if (!result.isSuccess) {
      state.removeListener(_onTabSourceChanged);
      state.dispose();
      throw AppWorkspaceStateException(
        result.failureCode ?? AppWorkspaceFailureCode.duplicateTabIdentity,
        'Failed to open web tab: ${result.failureCode}',
      );
    }

    return result.value!;
  }

  bool selectTab(AppWorkspaceTabIdentity identity) {
    if (_isDisposed) return false;
    return _workspaceController.selectTab(identity);
  }

  void reorderTab(AppWorkspaceTabIdentity identity, int targetIndex) {
    if (_isDisposed) return;
    _workspaceController.reorderTab(identity, targetIndex);
  }

  Future<bool> requestCloseTab(AppWorkspaceTabIdentity identity) async {
    if (_isDisposed) return false;
    final result = await _workspaceController.requestCloseTab(identity);
    return result.isSuccess;
  }

  Future<bool> requestCloseActiveTab() async {
    if (_isDisposed) return false;
    final active = activeTab;
    if (active == null) return false;
    return requestCloseTab(active.identity);
  }

  Future<void> goBack() async {
    if (_isDisposed) return;
    await activeTabState?.goBack();
  }

  Future<void> goForward() async {
    if (_isDisposed) return;
    await activeTabState?.goForward();
  }

  Future<void> reload() async {
    if (_isDisposed) return;
    await activeTabState?.reload();
  }

  Future<void> goHome() async {
    if (_isDisposed) return;
    await loadUrl(homeUrl);
  }

  Future<void> loadUrl(Uri url) async {
    if (_isDisposed) return;
    final state = activeTabState;
    if (state != null) {
      await state.loadUrl(url);
    }
  }

  void toggleFavorite() {
    final url = currentUrl;
    if (url == null) return;
    final nowFav = !isFavorite;
    setFavorite(url, nowFav);
  }

  void setFavorite(Uri url, bool fav) {
    if (_isDisposed) return;
    final changed = fav ? _favorites.add(url) : _favorites.remove(url);
    if (changed) {
      onFavoriteChanged?.call(url, fav);
      if (!_isDisposed) {
        notifyListeners();
      }
    }
  }

  void _onWorkspaceChanged() {
    if (_isDisposed) return;
    notifyListeners();
  }

  void _onTabSourceChanged() {
    if (_isDisposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _workspaceController.removeListener(_onWorkspaceChanged);
    for (final tab in _workspaceController.tabs) {
      tab.source.removeListener(_onTabSourceChanged);
    }
    _workspaceController.dispose();
    super.dispose();
  }
}

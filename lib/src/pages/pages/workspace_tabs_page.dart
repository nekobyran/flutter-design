import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_design_ui/flutter_design_ui.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';

import '../../shared/window_chrome.dart';
import '../../shared/windows_backdrop_controller.dart';

class WorkspaceTabsPage extends StatefulWidget {
  const WorkspaceTabsPage({super.key});

  @override
  State<WorkspaceTabsPage> createState() => _WorkspaceTabsPageState();
}

class _WorkspaceTabsPageState extends State<WorkspaceTabsPage> {
  late final FdTabController _tabs;
  late final FdTabTransferCoordinator _transfers;
  final FdDesktopTabBackend _backend =
      const FdDesktopTabBackend(wrapFramelessCaption: false);
  int _nextTab = 4;
  bool _allowPop = false;
  bool _closingPage = false;

  @override
  void initState() {
    super.initState();
    _tabs = FdTabController(
      tabs: <FdWorkspaceTab>[
        _createTab(1),
        _createTab(2),
        _createTab(3),
      ],
    );
    _transfers = FdTabTransferCoordinator(
      onDetachedTabClosed: (tab) => tab.session.dispose(),
    );
  }

  FdWorkspaceTab _createTab(int index) {
    final session = _WorkspaceDemoSession(
      id: 'workspace-tab-$index',
      label: '工作区 $index',
    );
    return FdWorkspaceTab(
      id: session.id,
      title: session.label,
      session: session,
      icon: Icons.description_outlined,
      builder: (_, rawSession) => _WorkspaceTabBody(
        session: rawSession as _WorkspaceDemoSession,
      ),
    );
  }

  void _addTab() {
    final tab = _createTab(_nextTab++);
    _tabs.add(tab);
  }

  Future<bool> _confirmClose(FdWorkspaceTab tab) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('关闭标签页？'),
            content: Text('关闭“${tab.title}”并释放它的会话状态。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('关闭'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _disposeClosedTab(FdWorkspaceTab tab) {
    tab.session.dispose();
  }

  Future<void> _reattach(FdDetachedTabRecord record) async {
    final restored = await _transfers.reattach(
      record.tab.id,
      target: _tabs,
    );
    if (!mounted || restored) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('无法重新附加 ${record.tab.title}')),
    );
  }

  Future<bool> _prepareToLeave() async {
    if (_transfers.detached.isEmpty &&
        _transfers.pendingWindowIds.isEmpty) {
      return true;
    }
    final closed = await _transfers.closeAllDetached();
    if (!mounted) return false;
    if (!closed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('仍有独立窗口拒绝关闭；工作区保持打开。')),
      );
      return false;
    }
    await Future<void>.delayed(Duration.zero);
    return true;
  }

  Future<void> _requestPop() async {
    if (_closingPage) return;
    _closingPage = true;
    final ready = await _prepareToLeave();
    if (!mounted) return;
    if (!ready) {
      _closingPage = false;
      return;
    }
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    for (final tab in _tabs.tabs) {
      tab.session.dispose();
    }
    _tabs.dispose();
    _transfers.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestPop());
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppPageHeader(
                title: '标签页 / 多窗口工作区',
                subtitle: '标签状态属于 durable session；FlutterView 只承载当前视图。',
                leading: IconButton(
                  onPressed: _requestPop,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                actions: [
                  IconButton(
                    onPressed: _addTab,
                    tooltip: '新建标签页',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              AnimatedBuilder(
                animation: _transfers,
                builder: (context, _) {
                  final records = _transfers.detached;
                  if (records.isEmpty) return const SizedBox.shrink();
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    color: FdSurfaceTheme.of(context).containerLow,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('独立窗口：'),
                        for (final record in records)
                          OutlinedButton.icon(
                            onPressed: () => unawaited(_reattach(record)),
                            icon: const Icon(Icons.call_merge_rounded, size: 18),
                            label: Text('重新附加 ${record.tab.title}'),
                          ),
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: FdTabWorkspace(
                  controller: _tabs,
                  transferCoordinator: _transfers,
                  tearOffBackend: _backend,
                  onCloseRequested: _confirmClose,
                  onClosed: _disposeClosedTab,
                  detachedWindowBuilder: (_, host) =>
                      _DetachedWorkspaceHost(host: host),
                  emptyBuilder: (context) => Center(
                    child: FilledButton.icon(
                      onPressed: _addTab,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('新建标签页'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetachedWorkspaceHost extends StatefulWidget {
  const _DetachedWorkspaceHost({required this.host});

  final FdDetachedTabHost host;

  @override
  State<_DetachedWorkspaceHost> createState() => _DetachedWorkspaceHostState();
}

class _DetachedWorkspaceHostState extends State<_DetachedWorkspaceHost> {
  final WindowsBackdropController _backdrop = WindowsBackdropController.instance;
  int? _viewId;

  @override
  void initState() {
    super.initState();
    _backdrop.addListener(_handleBackdropChanged);
    widget.host.addListener(_handleHostChanged);
  }

  void _handleHostChanged() {
    final viewId = _viewId;
    if (viewId == null) return;
    unawaited(
      _backdrop.applyToView(
        viewId,
        closable: widget.host.tab?.canClose ?? true,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final viewId = FdWorkspaceViewScope.maybeViewIdOf(context);
    if (viewId == null || viewId == _viewId) return;
    final previous = _viewId;
    _viewId = viewId;
    if (previous != null) _backdrop.forgetView(previous);
    unawaited(
      _backdrop.applyToView(
        viewId,
        closable: widget.host.tab?.canClose ?? true,
      ),
    );
  }

  void _handleBackdropChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _backdrop.removeListener(_handleBackdropChanged);
    widget.host.removeListener(_handleHostChanged);
    final viewId = _viewId;
    if (viewId != null) _backdrop.forgetView(viewId);
    super.dispose();
  }

  ThemeData _themeForView(BuildContext context) {
    final base = Theme.of(context);
    final effective = _backdrop.effectiveForView(_viewId);
    final mode = effective ? FdSurfaceMode.backdrop : FdSurfaceMode.opaque;
    final surfaces = FdSurfaceTheme.fromScheme(base.colorScheme, mode);
    return base.copyWith(
      canvasColor: effective ? Colors.transparent : base.colorScheme.surface,
      scaffoldBackgroundColor:
          effective ? Colors.transparent : base.colorScheme.surface,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: effective ? Colors.transparent : base.colorScheme.surface,
      ),
      extensions: <ThemeExtension<dynamic>>[
        for (final extension in base.extensions.values)
          if (extension is! FdSurfaceTheme) extension,
        surfaces,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _themeForView(context),
      child: Builder(
        builder: (context) => AnimatedBuilder(
          animation: widget.host,
          builder: (context, _) {
            final tab = widget.host.tab;
            return WindowChrome(
              title: tab?.title ?? 'Flutter Design',
              titleIcon: Icons.tab_rounded,
              child: tab == null
                  ? ColoredBox(
                      color: FdSurfaceTheme.of(context).root,
                      child: const Center(child: CircularProgressIndicator()),
                    )
                  : ColoredBox(
                      color: FdSurfaceTheme.of(context).root,
                      child: tab.builder(context, tab.session),
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _WorkspaceDemoSession extends FdTabSession {
  _WorkspaceDemoSession({
    required super.id,
    required this.label,
  });

  final String label;
  int counter = 0;
  int hostMoves = 0;

  void increment() {
    counter += 1;
    notifyListeners();
  }

  @override
  void didMoveHost() {
    hostMoves += 1;
    super.didMoveHost();
  }
}

class _WorkspaceTabBody extends StatelessWidget {
  const _WorkspaceTabBody({required this.session});

  final _WorkspaceDemoSession session;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        return ColoredBox(
          color: FdSurfaceTheme.of(context).surface,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.tab_rounded,
                      size: 48,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      session.label,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '计数 ${session.counter} · 已迁移 ${session.hostMoves} 次',
                      key: ValueKey('workspace-session-${session.id}'),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: session.increment,
                      child: const Text('修改 durable session'),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '拖动上方标签可重排；拖出标签栏会创建独立窗口。'
                      '重新附加后这里的状态保持不变。',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

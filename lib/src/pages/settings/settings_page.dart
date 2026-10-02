import 'package:flutter/material.dart';

import '../../shared/widgets/adaptive_master_detail_layout.dart';
import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_master_detail_pane_header.dart';
import '../../theme/app_page_transitions.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.themeMode,
    this.showNavigationTitle = true,
    this.acrylicMaterialEnabled = true,
    this.acrylicMaterialAvailable = false,
    required this.onThemeModeChanged,
    this.onShowNavigationTitleChanged,
    this.onAcrylicMaterialChanged,
  });

  final ThemeMode themeMode;
  final bool showNavigationTitle;

  /// Whether the desktop material is wanted. Kept separately from
  /// [acrylicMaterialAvailable] so the preference survives on platforms that
  /// cannot render the material at all.
  final bool acrylicMaterialEnabled;

  /// Whether this platform can actually arm the material. When false the switch
  /// is shown disabled rather than hidden, so the setting is discoverable.
  final bool acrylicMaterialAvailable;

  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<bool>? onShowNavigationTitleChanged;
  final ValueChanged<bool>? onAcrylicMaterialChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const double _masterDetailBreakpoint = 920;
  static double _rememberedSettingsMasterWidth = 360;

  double _settingsMasterWidth = _rememberedSettingsMasterWidth;

  final GlobalKey _detailPaneCaptureKey = GlobalKey();
  final ValueNotifier<Rect?> _detailPaneRect = ValueNotifier<Rect?>(null);
  final List<ScrollController> _detailScrollControllers = List.generate(
    4,
    (_) => ScrollController(),
  );

  late ThemeMode _themeMode;
  late bool _showNavigationTitle;
  late bool _acrylicMaterialEnabled;
  int _previewSection = 0;
  int? _explicitSection;
  bool _compactDetailRouteOpen = false;
  bool? _lastWide;
  bool _animateWidePreviewEntry = false;
  bool _reduceMotionPreview = false;
  bool _highContrastPreview = false;

  static const _sections = [
    (icon: Icons.palette_outlined, title: '外观', subtitle: '主题、颜色与显示密度'),
    (icon: Icons.animation_outlined, title: '动效', subtitle: '转场与减少动态效果'),
    (icon: Icons.accessibility_new_rounded, title: '无障碍', subtitle: '对比度与辅助标签'),
    (icon: Icons.info_outline_rounded, title: '关于模板', subtitle: '结构与使用说明'),
  ];

  int get _visibleSection => _explicitSection ?? _previewSection;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.themeMode;
    _showNavigationTitle = widget.showNavigationTitle;
    _acrylicMaterialEnabled = widget.acrylicMaterialEnabled;
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeMode != widget.themeMode) {
      _themeMode = widget.themeMode;
    }
    if (oldWidget.showNavigationTitle != widget.showNavigationTitle) {
      _showNavigationTitle = widget.showNavigationTitle;
    }
    if (oldWidget.acrylicMaterialEnabled != widget.acrylicMaterialEnabled) {
      _acrylicMaterialEnabled = widget.acrylicMaterialEnabled;
    }
  }

  bool _isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= _masterDetailBreakpoint;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wide = _isWide(context);
    final wasWide = _lastWide;
    _lastWide = wide;

    final explicit = _explicitSection;
    if (wasWide == false && wide) {
      _animateWidePreviewEntry = explicit == null;
    } else if (!wide) {
      _animateWidePreviewEntry = false;
    }
    if (wasWide == true &&
        !wide &&
        explicit != null &&
        !_compactDetailRouteOpen) {
      final originLeft = _detailPaneRect.value?.left;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _isWide(context) || _compactDetailRouteOpen) return;
        _openCompactDetail(explicit, orientationOriginLeft: originLeft);
      });
    }
  }

  @override
  void dispose() {
    _detailPaneRect.dispose();
    for (final controller in _detailScrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _scheduleDetailPaneCapture() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isWide(context)) return;
      final renderObject = _detailPaneCaptureKey.currentContext
          ?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
      if (_detailPaneRect.value != rect) _detailPaneRect.value = rect;
    });
  }

  Future<void> _openCompactDetail(
    int section, {
    double? orientationOriginLeft,
  }) async {
    if (!mounted || _compactDetailRouteOpen) return;
    setState(() {
      _previewSection = section;
      _explicitSection = section;
      _compactDetailRouteOpen = true;
    });
    if (orientationOriginLeft == null) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }

    final collapseToWide = ValueNotifier<bool>(false);
    late final AppIndependentPageRoute<void> route;
    route = AppIndependentPageRoute<void>(
      settings: const RouteSettings(name: 'settings-detail'),
      transitionDuration: orientationOriginLeft == null
          ? appIndependentPageTransitionDuration
          : const Duration(milliseconds: 240),
      reverseTransitionDuration: appIndependentPageReverseTransitionDuration,
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        return _SettingsCompactDetailHost(
          breakpoint: _masterDetailBreakpoint,
          onBecameWide: () {
            if (!collapseToWide.value) collapseToWide.value = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (route.isActive && routeContext.mounted) {
                Navigator.of(routeContext).pop();
              }
            });
          },
          child: StatefulBuilder(
            builder: (routeContext, setRouteState) {
              return Scaffold(
                body: Material(
                  color: Theme.of(routeContext).colorScheme.surface,
                  child: Column(
                    key: const ValueKey('settings-compact-detail-route'),
                    children: [
                      AppMasterDetailPaneHeader(
                        key: ValueKey(
                          'settings-compact-detail-header-$section',
                        ),
                        title: _sections[section].title,
                        leading: IconButton(
                          onPressed: () => Navigator.of(routeContext).pop(),
                          tooltip: '返回',
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      Expanded(
                        child: SafeArea(
                          top: false,
                          child: _detail(
                            section,
                            routeRefresh: () => setRouteState(() {}),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
      transitionsBuilder: (routeContext, animation, secondaryAnimation, child) {
        return ValueListenableBuilder<bool>(
          valueListenable: collapseToWide,
          builder: (context, collapse, _) {
            final orientationEntry =
                orientationOriginLeft != null &&
                animation.status != AnimationStatus.reverse;
            if (collapse || orientationEntry) {
              return ValueListenableBuilder<Rect?>(
                valueListenable: _detailPaneRect,
                builder: (context, targetRect, _) {
                  final originLeft = collapse
                      ? targetRect?.left ?? orientationOriginLeft ?? 0
                      : orientationOriginLeft ?? 0;
                  return AnimatedBuilder(
                    animation: animation,
                    child: child,
                    builder: (context, child) {
                      final progress = Curves.easeInOutCubicEmphasized
                          .transform(animation.value);
                      return Transform.translate(
                        key: const ValueKey(
                          'settings-master-detail-orientation-translate',
                        ),
                        offset: Offset(originLeft * (1 - progress), 0),
                        child: child,
                      );
                    },
                  );
                },
              );
            }
            return const AppIndependentPageTransitionsBuilder()
                .buildTransitions(
                  route,
                  routeContext,
                  animation,
                  secondaryAnimation,
                  child,
                );
          },
        );
      },
    );

    await Navigator.of(context).push<void>(route);
    collapseToWide.dispose();
    if (mounted) {
      setState(() => _compactDetailRouteOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final desktop = _isWide(context);
    return desktop ? _buildDesktop(context) : _buildCompact(context);
  }

  Widget _buildDesktop(BuildContext context) {
    _scheduleDetailPaneCapture();
    final section = _visibleSection;
    return AppAdaptiveMasterDetailLayout(
      outerPadding: EdgeInsets.zero,
      gap: 0,
      detailRadius: 24,
      masterWidth: _settingsMasterWidth,
      masterMinWidth: 304,
      masterMaxWidth: 500,
      onMasterWidthChanged: (value) =>
          setState(() => _settingsMasterWidth = value),
      onMasterResizeEnd: () => setState(() {
        _settingsMasterWidth = _settingsMasterWidth.clamp(304.0, 500.0);
        _rememberedSettingsMasterWidth = _settingsMasterWidth;
      }),
      masterColor: Theme.of(context).colorScheme.surface,
      detailColor: Theme.of(context).colorScheme.surfaceContainerLow,
      masterKey: const ValueKey('settings-wide-master'),
      detailKey: const ValueKey('settings-wide-detail'),
      master: Column(
        children: [
          AppMasterDetailPaneHeader(
            key: const ValueKey('settings-master-header'),
            title: '设置',
            safeAreaLeft: false,
            safeAreaRight: false,
            leading: Navigator.of(context).canPop()
                ? IconButton(
                    tooltip: '返回',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : null,
          ),
          Expanded(
            child: SafeArea(
              left: false,
              top: false,
              right: false,
              bottom: false,
              child: _SettingsMaster(
                selected: section,
                onSelected: (value) => setState(() {
                  _previewSection = value;
                  _explicitSection = value;
                }),
              ),
            ),
          ),
        ],
      ),
      detail: SizedBox.expand(
        key: _detailPaneCaptureKey,
        child: AppContentPageSwitcher(
          animateInitial: _animateWidePreviewEntry && _explicitSection == null,
          child: KeyedSubtree(
            key: ValueKey('settings-wide-detail-section-$section'),
            child: Column(
              children: [
                AppMasterDetailPaneHeader(
                  key: ValueKey('settings-detail-header-$section'),
                  title: _sections[section].title,
                  safeAreaLeft: false,
                  safeAreaRight: false,
                ),
                Expanded(
                  child: SafeArea(
                    left: false,
                    top: false,
                    right: false,
                    bottom: false,
                    child: _detail(section),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Column(
      children: [
        AppMasterDetailPaneHeader(
          key: const ValueKey('settings-master-header'),
          title: '设置',
          leading: Navigator.of(context).canPop()
              ? IconButton(
                  tooltip: '返回',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                )
              : null,
        ),
        Expanded(
          child: SafeArea(
            top: false,
            bottom: false,
            child: _SettingsMaster(
              selected: _compactDetailRouteOpen ? _visibleSection : -1,
              onSelected: _openCompactDetail,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detail(int index, {VoidCallback? routeRefresh}) {
    void updateDetail(VoidCallback mutation) {
      setState(mutation);
      routeRefresh?.call();
    }

    return switch (index) {
      0 => _SettingsDetail(
        controller: _detailScrollControllers[index],
        children: [
          _SettingsGroup(
            title: '主题模式',
            children: [
              RadioGroup<ThemeMode>(
                groupValue: _themeMode,
                onChanged: (value) {
                  if (value == null) return;
                  updateDetail(() => _themeMode = value);
                  widget.onThemeModeChanged(value);
                },
                child: const Column(
                  children: [
                    RadioListTile(
                      value: ThemeMode.system,
                      title: Text('跟随系统'),
                      subtitle: Text('自动匹配设备的亮暗模式'),
                    ),
                    RadioListTile(value: ThemeMode.light, title: Text('亮色')),
                    RadioListTile(value: ThemeMode.dark, title: Text('暗色')),
                  ],
                ),
              ),
            ],
          ),
          _SettingsGroup(
            title: '显示',
            children: [
              SwitchListTile(
                key: const ValueKey('settings-show-navigation-title'),
                value: _showNavigationTitle,
                onChanged: widget.onShowNavigationTitleChanged == null
                    ? null
                    : (value) {
                        updateDetail(() => _showNavigationTitle = value);
                        widget.onShowNavigationTitleChanged!(value);
                      },
                title: const Text('显示软件标题'),
                subtitle: const Text('关闭后侧栏顶部仅保留居中的软件图标'),
              ),
              SwitchListTile(
                key: const ValueKey('settings-acrylic-material'),
                value: _acrylicMaterialEnabled,
                onChanged:
                    widget.acrylicMaterialAvailable &&
                        widget.onAcrylicMaterialChanged != null
                    ? (value) {
                        updateDetail(() => _acrylicMaterialEnabled = value);
                        widget.onAcrylicMaterialChanged!(value);
                      }
                    : null,
                title: const Text('亚克力材质'),
                subtitle: Text(
                  widget.acrylicMaterialAvailable
                      ? '标题栏、侧栏与页面背景使用桌面毛玻璃材质'
                      : '当前平台不支持桌面毛玻璃材质',
                ),
              ),
              const ListTile(
                title: Text('界面密度'),
                subtitle: Text('标准'),
                trailing: Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
      1 => _SettingsDetail(
        controller: _detailScrollControllers[index],
        children: [
          _SettingsGroup(
            title: '动态效果',
            children: [
              SwitchListTile(
                value: _reduceMotionPreview,
                onChanged: (value) =>
                    updateDetail(() => _reduceMotionPreview = value),
                title: const Text('减少动态效果'),
                subtitle: const Text('取消位移、缩放和交错延迟'),
              ),
            ],
          ),
          const _SettingsGroup(
            title: '转场时长',
            children: [
              ListTile(
                title: Text('独立页面'),
                trailing: SizedBox(
                  width: 64,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text('176/128 ms'),
                  ),
                ),
              ),
              Divider(indent: 32, endIndent: 32),
              ListTile(title: Text('同路由内容'), trailing: Text('220 ms')),
            ],
          ),
        ],
      ),
      2 => _SettingsDetail(
        controller: _detailScrollControllers[index],
        children: [
          _SettingsGroup(
            title: '视觉',
            children: [
              SwitchListTile(
                value: _highContrastPreview,
                onChanged: (value) =>
                    updateDetail(() => _highContrastPreview = value),
                title: const Text('高对比度预览'),
                subtitle: const Text('检查正文与状态对比度'),
              ),
            ],
          ),
          const _SettingsGroup(
            title: '语义',
            children: [
              ListTile(
                leading: Icon(Icons.check_circle_outline),
                title: Text('图标按钮均包含辅助标签'),
                trailing: Text('通过'),
              ),
            ],
          ),
        ],
      ),
      _ => _SettingsDetail(
        controller: _detailScrollControllers[index],
        children: [
          _SettingsGroup(
            title: 'Luma UI Lab',
            children: [
              ListTile(
                title: Text('Material 3 自适应 UI 展示模板'),
                subtitle: Text('Flutter shared UI · Windows + Android'),
              ),
              ListTile(title: Text('版本'), trailing: Text('1.0.0')),
            ],
          ),
        ],
      ),
    };
  }
}

class _SettingsMaster extends StatelessWidget {
  const _SettingsMaster({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _SettingsPageState._sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 4),
        itemBuilder: (context, index) {
          final section = _SettingsPageState._sections[index];
          return AppMasterDetailSelectionTile(
            key: ValueKey('settings-master-item-$index'),
            selected: selected == index,
            leading: Icon(section.icon),
            title: Text(section.title),
            subtitle: Text(section.subtitle),
            trailing: selected < 0
                ? const Icon(Icons.chevron_right_rounded)
                : null,
            onTap: () => onSelected(index),
          );
        },
      ),
    );
  }
}

class _SettingsDetail extends StatelessWidget {
  const _SettingsDetail({required this.controller, required this.children});

  final ScrollController controller;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 48),
      children: children,
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsCompactDetailHost extends StatefulWidget {
  const _SettingsCompactDetailHost({
    required this.breakpoint,
    required this.onBecameWide,
    required this.child,
  });

  final double breakpoint;
  final VoidCallback onBecameWide;
  final Widget child;

  @override
  State<_SettingsCompactDetailHost> createState() =>
      _SettingsCompactDetailHostState();
}

class _SettingsCompactDetailHostState
    extends State<_SettingsCompactDetailHost> {
  bool _collapseRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wide = MediaQuery.sizeOf(context).width >= widget.breakpoint;
    if (!wide) {
      _collapseRequested = false;
      return;
    }
    if (_collapseRequested) return;
    _collapseRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || MediaQuery.sizeOf(context).width < widget.breakpoint) {
        return;
      }
      widget.onBecameWide();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

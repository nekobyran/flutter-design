import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../shared/widgets/app_slider_overlay.dart';
import 'package:flutter_design/flutter_design.dart'
    show
        AppAnchoredDropdown,
        AppDropdownItem,
        AppResponsiveGrid,
        AppResponsiveGridItemSizing;

import '../../shared/platform/app_dynamic_island_message_platform.dart';
import '../../shared/platform/app_file_picker_platform.dart';
import '../../shared/platform/showcase_demo_file_platform.dart';

import '../../shared/widgets/adaptive_action_menu.dart';
import '../../shared/widgets/adaptive_master_detail_layout.dart';
import '../../shared/widgets/adaptive_multi_select_action_bar.dart';
import '../../shared/widgets/adaptive_navigation_bar.dart';
import '../../shared/widgets/app_acrylic_material.dart';
import '../../shared/widgets/app_adaptive_conversation_sidebar.dart';
import '../../shared/widgets/app_category_bar.dart';
import '../../shared/widgets/app_circular_capacity_indicator.dart';
import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_custom_painted_control.dart';
import '../../shared/widgets/app_dynamic_island_message.dart';
import '../../shared/widgets/app_file_picker.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_image_viewer_editor.dart';
import '../../shared/widgets/app_liquid_glass_bottom_bar.dart';
import '../../shared/widgets/app_wavy_progress_indicator.dart';
import '../../shared/widgets/app_master_detail_page_route.dart';
import '../../shared/widgets/app_master_detail_pane_header.dart';
import '../../shared/widgets/app_auto_page_back_button.dart';
import '../../shared/widgets/app_music_player.dart';
import '../../shared/widgets/app_open_with.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_paged_project_list.dart';
import '../../shared/widgets/app_seamless_card.dart';
import '../../shared/widgets/app_sidebar_layout.dart';
import '../../shared/widgets/app_sidebar_master_detail_layout.dart';
import '../../shared/widgets/app_text_editor.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/app_video_player.dart';
import '../../shared/widgets/app_web_page.dart';
import '../../theme/app_page_transitions.dart';

import 'control_catalog.dart';
import '../animation/ready_motion_demo.dart';

const _demoMusicTracks = <(String, String, Duration)>[
  ('Material Night', 'Luma Sessions', Duration(minutes: 3, seconds: 46)),
  ('Soft Container', 'Adaptive Echo', Duration(minutes: 4, seconds: 8)),
  ('Shared Axis', 'Motion Lab', Duration(minutes: 2, seconds: 58)),
];

const _demoProjects = <(String, String, IconData)>[
  ('Luma Player', '跨平台媒体工作区', Icons.play_circle_outline_rounded),
  ('Neko Notes', '本地优先知识库', Icons.edit_note_rounded),
  ('Material Files', '自适应文件管理', Icons.folder_copy_outlined),
  ('Motion Lab', 'Material 动效实验台', Icons.animation_rounded),
  ('Pixel Sync', '多设备状态同步', Icons.sync_rounded),
  ('Canvas Deck', '演示与原型画布', Icons.dashboard_customize_outlined),
  ('Orbit Tasks', '项目任务看板', Icons.view_kanban_outlined),
  ('Acrylic Shell', 'Windows 材质窗口', Icons.window_rounded),
  ('Color Studio', '动态配色编辑器', Icons.palette_outlined),
  ('Type Scale', '桌面端字体预览', Icons.text_fields_rounded),
  ('Window Chrome', '自绘标题栏工作区', Icons.web_asset_rounded),
  ('Offline Vault', '离线资源索引', Icons.inventory_2_outlined),
  ('Grid Composer', '响应式布局设计器', Icons.grid_view_rounded),
  ('Signal Monitor', '设备容量监控', Icons.monitor_heart_outlined),
  ('Release Center', '构建与发布管理', Icons.rocket_launch_outlined),
];

Scaffold _componentPage({
  Key? key,
  required AppPageHeader header,
  required Widget body,
  Widget? bottomNavigationBar,
  Widget? floatingActionButton,
}) => Scaffold(
  key: key,
  body: Column(
    children: [
      header,
      Expanded(child: body),
    ],
  ),
  bottomNavigationBar: bottomNavigationBar,
  floatingActionButton: floatingActionButton,
);

class ControlTestPage extends StatefulWidget {
  const ControlTestPage({super.key, required this.definition});

  final ControlDefinition definition;

  @override
  State<ControlTestPage> createState() => _ControlTestPageState();
}

class _ControlTestPageState extends State<ControlTestPage> {
  bool _toggle = true;
  bool _checked = false;
  double _slider = .58;
  String _choice = '标准';
  final Set<String> _filters = {'可交互'};
  String _segment = '预览';
  String _radioChoice = 'A';
  String _dropdownChoice = '标准';
  int _index = 0;
  int _category = 0;
  String _conversationSidebarSelectedId = 'design';
  int _standardPreviewIndex = 0;
  int? _standardExplicitIndex;
  final GlobalKey _standardDetailPaneCaptureKey = GlobalKey();
  final ValueNotifier<Rect?> _standardDetailPaneRect = ValueNotifier<Rect?>(
    null,
  );
  bool _standardCompactDetailRouteOpen = false;
  bool? _standardLastWide;
  bool _standardAnimateWidePreviewEntry = false;
  int _sidebarContextIndex = 0;

  bool _compactSidebarOpen = false;
  bool _sidebarMasterDetailExpanded = true;
  double? _standardMasterWidth;
  double? _sidebarMasterWidth;
  bool _sidebarExpanded = false;
  int _selectedCount = 2;
  final AppToastController _toastController = AppToastController();
  final AppDynamicIslandMessageController _dynamicIslandController =
      AppDynamicIslandMessageController();
  final AppDynamicIslandMessagePlatform _dynamicIslandPlatform =
      const MethodChannelAppDynamicIslandMessagePlatform();
  String _dynamicIslandExternalStatus = '尚未检查应用外浮窗能力';

  bool _alternateContent = false;
  double _capacityProgress = .68;
  int _projectPageSize = 6;
  int _projectPage = 1;
  AppFileEntry? _selectedFile;
  Timer? _mediaTicker;
  AppVideoPlayerState _videoState = const AppVideoPlayerState(
    position: Duration(seconds: 38),
    duration: Duration(minutes: 4, seconds: 12),
    volume: .72,
  );
  AppImageEditState _imageState = const AppImageEditState();
  int _musicTrackIndex = 0;
  AppMusicPlayerState _musicState = const AppMusicPlayerState(
    title: 'Material Night',
    artist: 'Luma Sessions',
    position: Duration(seconds: 52),
    duration: Duration(minutes: 3, seconds: 46),
    volume: .68,
  );
  // Only the native open-with demo needs a temporary file. Other component
  // pages, including browser previews, must not touch the native file system.
  late final Future<String> _openWithDemoPath = createOpenWithShowcaseFile();

  bool _standardIsWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >=
      AppAdaptiveMasterDetailLayout.breakpointFor(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.definition.kind != ControlDemoKind.adaptiveMasterDetail) return;
    final wide = _standardIsWide(context);
    final wasWide = _standardLastWide;
    _standardLastWide = wide;
    final explicit = _standardExplicitIndex;
    if (wasWide == false && wide) {
      _standardAnimateWidePreviewEntry = explicit == null;
    } else if (!wide) {
      _standardAnimateWidePreviewEntry = false;
    }
    if (wasWide == true &&
        !wide &&
        explicit != null &&
        !_standardCompactDetailRouteOpen) {
      final originLeft = _standardDetailPaneRect.value?.left;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _standardIsWide(context) ||
            _standardCompactDetailRouteOpen) {
          return;
        }
        _openStandardCompactDetail(explicit, orientationOriginLeft: originLeft);
      });
    }
  }

  void _scheduleStandardDetailPaneCapture() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_standardIsWide(context)) return;
      final renderObject = _standardDetailPaneCaptureKey.currentContext
          ?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
      if (_standardDetailPaneRect.value != rect) {
        _standardDetailPaneRect.value = rect;
      }
    });
  }

  Future<void> _openStandardCompactDetail(
    int index, {
    double? orientationOriginLeft,
  }) async {
    if (!mounted || _standardCompactDetailRouteOpen) return;
    setState(() {
      _standardPreviewIndex = index;
      _standardExplicitIndex = index;
      _standardCompactDetailRouteOpen = true;
    });
    if (orientationOriginLeft == null) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }

    late final AppMasterDetailPageRoute<void> route;
    final breakpoint = AppAdaptiveMasterDetailLayout.breakpointFor(context);
    route = AppMasterDetailPageRoute<void>(
      settings: const RouteSettings(name: 'catalog-standard-master-detail'),
      entryOriginLeft: orientationOriginLeft,
      targetPaneRect: _standardDetailPaneRect,
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        return _StandardCompactDetailHost(
          breakpoint: breakpoint,
          onBecameWide: () => route.collapseToPane(routeContext),
          child: _StandardDetailPane(
            selectedIndex: index,
            onBack: () => Navigator.of(routeContext).pop(),
          ),
        );
      },
    );

    await Navigator.of(context).push<void>(route);
    if (mounted) {
      setState(() => _standardCompactDetailRouteOpen = false);
    }
  }

  @override
  void dispose() {
    _mediaTicker?.cancel();
    _standardDetailPaneRect.dispose();
    _toastController.dispose();
    _dynamicIslandController.dispose();
    super.dispose();
  }

  void _ensureMediaTicker() {
    _mediaTicker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!_videoState.playing && !_musicState.playing) {
        _mediaTicker?.cancel();
        _mediaTicker = null;
        return;
      }
      setState(() {
        if (_videoState.playing) {
          final next = _videoState.position + const Duration(seconds: 1);
          _videoState = next >= _videoState.duration
              ? _videoState.copyWith(
                  position: _videoState.duration,
                  playing: false,
                )
              : _videoState.copyWith(position: next);
        }
        if (_musicState.playing) {
          final next = _musicState.position + const Duration(seconds: 1);
          if (next >= _musicState.duration) {
            switch (_musicState.repeatMode) {
              case AppMusicRepeatMode.one:
                _musicState = _musicState.copyWith(position: Duration.zero);
              case AppMusicRepeatMode.all:
                _selectMusicTrack(
                  (_musicTrackIndex + 1) % _demoMusicTracks.length,
                );
              case AppMusicRepeatMode.off:
                _musicState = _musicState.copyWith(
                  position: _musicState.duration,
                  playing: false,
                );
            }
          } else {
            _musicState = _musicState.copyWith(position: next);
          }
        }
      });
    });
  }

  void _toggleVideoPlayback() {
    setState(
      () => _videoState = _videoState.copyWith(playing: !_videoState.playing),
    );
    if (_videoState.playing) _ensureMediaTicker();
  }

  void _toggleMusicPlayback() {
    setState(
      () => _musicState = _musicState.copyWith(playing: !_musicState.playing),
    );
    if (_musicState.playing) _ensureMediaTicker();
  }

  void _selectMusicTrack(int index) {
    _musicTrackIndex = index;
    final track = _demoMusicTracks[index];
    _musicState = _musicState.copyWith(
      title: track.$1,
      artist: track.$2,
      duration: track.$3,
      position: Duration.zero,
    );
  }

  void _showDynamicIslandPreview() {
    _dynamicIslandController.show(
      const AppDynamicIslandMessageData(
        appName: 'Luma UI Lab',
        title: '应用外消息',
        message: '窗口从 120×27 连续变形成 330×82，文字保持最终布局尺寸。',
      ),
    );
  }

  Future<void> _showDynamicIslandExternal() async {
    try {
      final supported = await _dynamicIslandPlatform.isSupported();
      if (!supported) {
        if (mounted) {
          setState(() => _dynamicIslandExternalStatus = '当前平台不支持应用外灵动岛浮窗');
        }
        return;
      }
      var permission = await _dynamicIslandPlatform.hasOverlayPermission();
      if (!permission) {
        permission = await _dynamicIslandPlatform.requestOverlayPermission();
        if (!permission) {
          if (mounted) {
            setState(
              () => _dynamicIslandExternalStatus = '已打开系统浮窗授权页；授权后再次点击“应用外显示”',
            );
          }
          return;
        }
      }
      await _dynamicIslandPlatform.showExternal(
        const AppDynamicIslandExternalMessage(
          appName: 'Luma UI Lab',
          title: '应用外消息',
          message: '该消息允许显示在其他应用上方。',
        ),
      );
      if (mounted) setState(() => _dynamicIslandExternalStatus = '应用外灵动岛已显示');
    } on AppDynamicIslandMessagePlatformException catch (error) {
      if (mounted) {
        setState(
          () =>
              _dynamicIslandExternalStatus = '${error.code}: ${error.message}',
        );
      }
    }
  }

  void _notify(String message) {
    AppToastScope.of(context).show(message: message);
  }

  @override
  Widget build(BuildContext context) {
    final definition = widget.definition;
    if (definition.presentation == ControlDemoPresentation.fullPage) {
      return _buildFullPageDemo(context, definition);
    }

    return _componentPage(
      header: _buildTestPageHeader(definition),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: _DemoPanel(child: _buildDemo(context, definition.kind)),
          ),
        ),
      ),
    );
  }

  AppPageHeader _buildTestPageHeader(ControlDefinition definition) {
    return AppPageHeader(
      key: const ValueKey('component-page-standard-header'),
      title: definition.title,
      subtitle: definition.englishName,
      actions: [
        if (definition.owned)
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: _OwnedTestBadge()),
          ),
      ],
    );
  }

  Widget _buildFullPageDemo(
    BuildContext context,
    ControlDefinition definition,
  ) {
    final selectedIndex = _index.clamp(0, 2).toInt();
    final pageKey = ValueKey('full-page-demo-${definition.id}');

    switch (definition.kind) {
      case ControlDemoKind.motionEffects:
        return ReadyMotionDemo(key: pageKey);
      case ControlDemoKind.floatingActionButton:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '这是完整页面；FloatingActionButton 使用真实 Scaffold 槽位固定在右下角。',
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _notify('FloatingActionButton'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('添加'),
          ),
        );
      case ControlDemoKind.navigationBar:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: Center(
            child: Text(
              '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (value) => setState(() => _index = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: '首页',
              ),
              NavigationDestination(
                icon: Icon(Icons.widgets_outlined),
                selectedIcon: Icon(Icons.widgets_rounded),
                label: '控件',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: '设置',
              ),
            ],
          ),
        );
      case ControlDemoKind.navigationRail:
        return Scaffold(
          key: pageKey,
          body: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (value) =>
                      setState(() => _index = value),
                  labelType: NavigationRailLabelType.all,
                  groupAlignment: 0,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: Text('首页'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.widgets_outlined),
                      selectedIcon: Icon(Icons.widgets_rounded),
                      label: Text('控件'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: Text('设置'),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      _FullPageInlineHeader(
                        definition: definition,
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      case ControlDemoKind.adaptiveNavigation:
        return KeyedSubtree(
          key: pageKey,
          child: AppAdaptiveNavigationBar(
            destinations: const [
              AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
              AppDestination(
                '控件',
                Icons.widgets_outlined,
                Icons.widgets_rounded,
              ),
              AppDestination(
                '设置',
                Icons.settings_outlined,
                Icons.settings_rounded,
              ),
            ],
            selectedIndex: selectedIndex,
            onDestinationSelected: (value) => setState(() => _index = value),
            sidebarResizable: true,
            child: SafeArea(
              child: Column(
                children: [
                  _FullPageInlineHeader(
                    definition: definition,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '当前目的地：${['首页', '控件', '设置'][selectedIndex]}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case ControlDemoKind.adaptiveConversationSidebar:
        return KeyedSubtree(
          key: pageKey,
          child: _buildDemo(context, definition.kind),
        );
      case ControlDemoKind.sidebarLayout:
        return ColoredBox(
          key: pageKey,
          color: AppAcrylicMaterial.windowFill(
            context,
            Theme.of(context).colorScheme.surface,
          ),
          child: SafeArea(
            child: AppSidebarLayout(
              expanded: _sidebarExpanded,
              header: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    const AppAutoPageBackButton(),
                    const SizedBox(width: 4),
                    Text(
                      definition.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          setState(() => _sidebarExpanded = !_sidebarExpanded),
                      tooltip: _sidebarExpanded ? '收起侧边栏' : '展开侧边栏',
                      icon: Icon(
                        _sidebarExpanded
                            ? Icons.menu_open_rounded
                            : Icons.menu_rounded,
                      ),
                    ),
                  ],
                ),
              ),
              sidebar: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                children: [
                  Text('项目', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  for (final item in const [
                    ('Remote', Icons.computer_rounded),
                    ('已安装', Icons.history_rounded),
                    ('更多', Icons.more_horiz_rounded),
                    ('nekostar', Icons.folder_outlined),
                    ('gamelauncher', Icons.folder_outlined),
                    ('Androidsimulator', Icons.folder_outlined),
                  ])
                    ListTile(
                      dense: true,
                      leading: Icon(item.$2, size: 20),
                      title: Text(item.$1),
                    ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<int>(
                          segments: [
                            ButtonSegment(value: 0, label: Text('聊天')),
                            ButtonSegment(value: 1, label: Text('来源')),
                          ],
                          selected: {0},
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'FlutterDesign Sidebar Motion',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '展开 192ms / 收起 160ms；sidebar 移动自身宽度 0.5 倍，正文移动完整 sidebar 宽度；顶部返回按钮与标题不参与运动。',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      case ControlDemoKind.sidebarMasterDetail:
        return Scaffold(
          key: pageKey,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 840;
              return AppSidebarMasterDetailLayout(
                compactSidebarOpen: _compactSidebarOpen,
                onCompactSidebarChanged: (value) =>
                    setState(() => _compactSidebarOpen = value),
                wideSidebarExpanded: _sidebarMasterDetailExpanded,
                sidebarWidth: _sidebarMasterWidth,
                onSidebarWidthChanged: (value) =>
                    setState(() => _sidebarMasterWidth = value),
                sidebarKey: const ValueKey('sidebar-master-detail-pane'),
                detailKey: const ValueKey('sidebar-master-detail-detail-pane'),
                sidebar: _SidebarContextPane(
                  selectedIndex: _sidebarContextIndex,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: (index) => setState(() {
                    _sidebarContextIndex = index;
                    _compactSidebarOpen = false;
                  }),
                ),
                detail: AppContentPageSwitcher(
                  child: KeyedSubtree(
                    key: ValueKey('sidebar-detail-$_sidebarContextIndex'),
                    child: _SidebarDetailPane(
                      selectedIndex: _sidebarContextIndex,
                      sidebarExpanded: wide
                          ? _sidebarMasterDetailExpanded
                          : _compactSidebarOpen,
                      onToggleSidebar: () => setState(() {
                        if (wide) {
                          _sidebarMasterDetailExpanded =
                              !_sidebarMasterDetailExpanded;
                        } else {
                          _compactSidebarOpen = !_compactSidebarOpen;
                        }
                      }),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      case ControlDemoKind.adaptiveMasterDetail:
        return Scaffold(
          key: pageKey,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >=
                  AppAdaptiveMasterDetailLayout.breakpointFor(context);
              final visibleIndex =
                  _standardExplicitIndex ?? _standardPreviewIndex;
              if (!wide) {
                return _StandardMasterPane(
                  selectedIndex: _standardCompactDetailRouteOpen
                      ? (_standardExplicitIndex ?? -1)
                      : -1,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: _openStandardCompactDetail,
                );
              }
              _scheduleStandardDetailPaneCapture();
              return AppAdaptiveMasterDetailLayout(
                masterWidth: _standardMasterWidth,
                onMasterWidthChanged: (value) =>
                    setState(() => _standardMasterWidth = value),
                outerPadding: EdgeInsets.zero,
                gap: 0,
                roundedDetail: false,
                masterColor: AppAcrylicMaterial.windowFill(
                  context,
                  Theme.of(context).colorScheme.surfaceContainerLow,
                ),
                detailColor: Theme.of(context).colorScheme.surface,
                masterKey: const ValueKey('standard-master-detail-master-pane'),
                detailKey: const ValueKey('standard-master-detail-detail-pane'),
                master: _StandardMasterPane(
                  selectedIndex: visibleIndex,
                  onBack: () => Navigator.of(context).maybePop(),
                  onSelected: (index) => setState(() {
                    _standardPreviewIndex = index;
                    _standardExplicitIndex = index;
                  }),
                ),
                detail: AppContentPageSwitcher(
                  animateInitial:
                      _standardAnimateWidePreviewEntry &&
                      _standardExplicitIndex == null,
                  child: KeyedSubtree(
                    key: ValueKey('standard-detail-$visibleIndex'),
                    child: _StandardDetailPane(selectedIndex: visibleIndex),
                  ),
                ),
              );
            },
          ),
        );
      case ControlDemoKind.independentPageTransition:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Push：260ms，前后页面 ±0.16W shared-axis；Pop：300ms，前景约前 22% 完成位移、前 26% 淡出，背景整段恢复。',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push<void>(
                      AppIndependentPageRoute<void>(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            const _IndependentTransitionDetailPage(),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('进入独立页面'),
                  ),
                ],
              ),
            ),
          ),
        );
      case ControlDemoKind.pinnedMultiSelectLayout:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: AppPinnedMultiSelectLayout(
            selectedCount: _selectedCount,
            totalCount: 12,
            onToggleSelectAll: () =>
                setState(() => _selectedCount = _selectedCount == 12 ? 0 : 12),
            actions: [
              AppMultiSelectAction(
                label: '复制',
                icon: Icons.copy_rounded,
                onPressed: () => _notify('复制'),
              ),
              AppMultiSelectAction(
                label: '移动',
                icon: Icons.drive_file_move_outline,
                onPressed: () => _notify('移动'),
              ),
              AppMultiSelectAction(
                label: '删除',
                icon: Icons.delete_outline_rounded,
                destructive: true,
                onPressed: () => _notify('删除'),
              ),
            ],
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: 12,
              itemBuilder: (context, index) {
                final selected = index < _selectedCount;
                return CheckboxListTile(
                  value: selected,
                  onChanged: (_) => setState(() {
                    if (selected) {
                      _selectedCount = (_selectedCount - 1)
                          .clamp(0, 12)
                          .toInt();
                    } else {
                      _selectedCount = (_selectedCount + 1)
                          .clamp(0, 12)
                          .toInt();
                    }
                  }),
                  secondary: const Icon(Icons.insert_drive_file_outlined),
                  title: Text('示例文件 ${index + 1}'),
                  subtitle: const Text('完整页面列表内容'),
                );
              },
            ),
          ),
        );
      case ControlDemoKind.dynamicIslandMessage:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: _buildDemo(
                  context,
                  ControlDemoKind.dynamicIslandMessage,
                ),
              ),
            ),
          ),
        );
      case ControlDemoKind.webPage:
        return KeyedSubtree(key: pageKey, child: const AppWebPage());
      case ControlDemoKind.liquidGlassBottomBar:
        return _componentPage(
          key: pageKey,
          header: _buildTestPageHeader(definition),
          body: _buildDemo(context, definition.kind),
        );
      case ControlDemoKind.toast:
        return Scaffold(
          key: pageKey,
          body: AppToastHost(
            controller: _toastController,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _FullPageInlineHeader(
                    definition: definition,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
                      children: [
                        Text(
                          '三类 Toast 都使用真实生命周期进度；底部 Toast 支持堆叠、滚动、右滑清除，并在点击详情期间暂停计时。',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            FilledButton.tonalIcon(
                              key: const ValueKey('show-bottom-toast'),
                              onPressed: () => _toastController.show(
                                title: '底部通知',
                                message: '从底部渐隐上移并先放大再回缩；右滑可清除，点击可展开详情并复制文本。',
                              ),
                              icon: const Icon(
                                Icons.vertical_align_bottom_rounded,
                              ),
                              label: const Text('底部 Toast'),
                            ),
                            FilledButton.tonalIcon(
                              key: const ValueKey('show-top-right-toast'),
                              onPressed: () => _toastController.show(
                                title: '右上通知',
                                message: '卡片先以较大面积出现再缩回，文字从约 10° 倾斜复位并渐显。',
                                placement: AppToastPlacement.topRight,
                              ),
                              icon: const Icon(Icons.north_east_rounded),
                              label: const Text('右上 Toast'),
                            ),
                            FilledButton.tonalIcon(
                              key: const ValueKey('show-top-toast'),
                              onPressed: () => _toastController.show(
                                title: '上方通知',
                                message: '本体从中心向左右展开，关闭时严格反向收拢。',
                                placement: AppToastPlacement.top,
                                onTap: (_) async => _notify('上方 Toast 自定义点击事件'),
                              ),
                              icon: const Icon(
                                Icons.vertical_align_top_rounded,
                              ),
                              label: const Text('上方 Toast'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: _toastController.clear,
                          icon: const Icon(Icons.clear_all_rounded),
                          label: const Text('清除全部 Toast'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      default:
        throw StateError(
          '${definition.kind} is not configured as a full-page control demo.',
        );
    }
  }

  Widget _buildDemo(BuildContext context, ControlDemoKind kind) {
    return switch (kind) {
      ControlDemoKind.motionEffects => const ReadyMotionDemo(),
      ControlDemoKind.filledButton => Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton(
            onPressed: () => _notify('FilledButton'),
            child: const Text('主要操作'),
          ),
          FilledButton.tonal(
            onPressed: () => _notify('FilledButton.tonal'),
            child: const Text('次要操作'),
          ),
        ],
      ),
      ControlDemoKind.outlinedButton => OutlinedButton.icon(
        onPressed: () => _notify('OutlinedButton'),
        icon: const Icon(Icons.open_in_new_rounded),
        label: const Text('普通操作'),
      ),
      ControlDemoKind.iconButton => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: () => _notify('IconButton'),
            tooltip: '收藏',
            icon: const Icon(Icons.favorite_border_rounded),
          ),
          IconButton.filledTonal(
            onPressed: () => _notify('IconButton.filledTonal'),
            tooltip: '固定',
            icon: const Icon(Icons.push_pin_outlined),
          ),
        ],
      ),
      ControlDemoKind.switchControl => SwitchListTile(
        title: const Text('启用即时预览'),
        value: _toggle,
        onChanged: (value) => setState(() => _toggle = value),
      ),
      ControlDemoKind.slider => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('当前值 ${(_slider * 100).round()}%'),
          AppSliderOverlay(
            child: Slider(
              value: _slider,
              label: '${(_slider * 100).round()}%',
              onChanged: (value) => setState(() => _slider = value),
            ),
          ),
        ],
      ),
      ControlDemoKind.choiceChip => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final label in const ['紧凑', '标准', '舒展'])
            ChoiceChip(
              label: Text(label),
              selected: _choice == label,
              onSelected: (_) => setState(() => _choice = label),
            ),
        ],
      ),
      ControlDemoKind.filterChip => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final label in const ['可交互', '含动效', '无障碍'])
            FilterChip(
              label: Text(label),
              selected: _filters.contains(label),
              onSelected: (selected) => setState(() {
                selected ? _filters.add(label) : _filters.remove(label);
              }),
            ),
        ],
      ),
      ControlDemoKind.textField => const TextField(
        decoration: InputDecoration(
          labelText: '项目名称',
          hintText: '输入内容进行测试',
          prefixIcon: Icon(Icons.drive_file_rename_outline),
        ),
      ),
      ControlDemoKind.videoPlayer => AppVideoPlayer(
        state: _videoState,
        title: 'Material Player · backend adapter demo',
        preview: const _DemoVideoPreview(),
        onPlayPause: _toggleVideoPlayback,
        onSeek: (value) =>
            setState(() => _videoState = _videoState.copyWith(position: value)),
        onVolumeChanged: (value) =>
            setState(() => _videoState = _videoState.copyWith(volume: value)),
        onMuteChanged: (value) =>
            setState(() => _videoState = _videoState.copyWith(muted: value)),
        onPlaybackSpeedChanged: (value) => setState(
          () => _videoState = _videoState.copyWith(playbackSpeed: value),
        ),
        onBrightnessChanged: (value) => setState(
          () => _videoState = _videoState.copyWith(brightness: value),
        ),
        onContrastChanged: (value) =>
            setState(() => _videoState = _videoState.copyWith(contrast: value)),
        onSaturationChanged: (value) => setState(
          () => _videoState = _videoState.copyWith(saturation: value),
        ),
        onFullscreen: () => _notify('全屏由宿主播放器后端/页面接管'),
      ),
      ControlDemoKind.imageViewerEditor => AppImageViewerEditor(
        state: _imageState,
        image: const _DemoImagePreview(),
        onChanged: (value) => setState(() => _imageState = value),
        onReset: () => setState(() => _imageState = const AppImageEditState()),
        onApply: (value) => _notify(
          '已应用：旋转 ${value.rotationQuarterTurns * 90}°，裁剪 ${(value.cropInset * 100).round()}%',
        ),
      ),
      ControlDemoKind.textEditor => AppTextEditor(
        initialText:
            '# Material 文本编辑器\n\n这是可直接输入、撤销、重做并保存的标准编辑控件。\n\n- Material 3 工具栏\n- 多行文本\n- 本地历史\n- 宿主保存回调',
        onSave: (value) => _notify('保存回调：${value.length} 字符'),
      ),
      ControlDemoKind.musicPlayer => AppMusicPlayer(
        state: _musicState,
        cover: const _DemoMusicCover(),
        onPlayPause: _toggleMusicPlayback,
        onPrevious: () => setState(
          () => _selectMusicTrack(
            (_musicTrackIndex - 1 + _demoMusicTracks.length) %
                _demoMusicTracks.length,
          ),
        ),
        onNext: () => setState(
          () => _selectMusicTrack(
            (_musicTrackIndex + 1) % _demoMusicTracks.length,
          ),
        ),
        onSeek: (value) =>
            setState(() => _musicState = _musicState.copyWith(position: value)),
        onVolumeChanged: (value) =>
            setState(() => _musicState = _musicState.copyWith(volume: value)),
        onShuffleChanged: (value) =>
            setState(() => _musicState = _musicState.copyWith(shuffle: value)),
        onRepeatModeChanged: (value) => setState(
          () => _musicState = _musicState.copyWith(repeatMode: value),
        ),
        onPlaylist: () => _notify('播放列表由宿主数据源提供'),
      ),
      ControlDemoKind.filePicker => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('此控件完全由 Flutter 绘制目录浏览窗口，不调用系统文件选择器、SAF 或 file_selector。'),
          const SizedBox(height: 16),
          AppFilePickerButton(
            key: const ValueKey('app-file-picker-button'),
            value: _selectedFile,

            filters: const [
              AppFileFilter(label: '所有文件'),
              AppFileFilter(label: '文档', extensions: ['txt', 'md', 'json']),
            ],
            onChanged: (file) => setState(() => _selectedFile = file),
          ),
          if (_selectedFile != null) ...[
            const SizedBox(height: 12),
            Text('已选择：${_selectedFile!.path}'),
            TextButton.icon(
              onPressed: () => setState(() => _selectedFile = null),
              icon: const Icon(Icons.close_rounded),
              label: const Text('清除选择'),
            ),
          ],
        ],
      ),
      ControlDemoKind.moreWaysToOpen => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('候选应用由平台枚举，但选择窗口完全由 Flutter 绘制；不会调用系统 Open With/Chooser。'),
          const SizedBox(height: 16),
          if (kIsWeb)
            const Text('浏览器无法枚举系统打开方式。请在 Windows 或 Android 展示应用中体验此原生能力。')
          else
            FutureBuilder<String>(
              future: _openWithDemoPath,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text('创建测试文件失败：${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const CircularProgressIndicator();
                }
                return AppMoreWaysToOpenButton(
                  path: snapshot.data!,
                  onOpened: (handler) => _notify('已使用 ${handler.label} 打开'),
                );
              },
            ),
        ],
      ),
      ControlDemoKind.segmentedButton => SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: '预览', label: Text('预览')),
          ButtonSegment(value: '源码', label: Text('源码')),
          ButtonSegment(value: '日志', label: Text('日志')),
        ],
        selected: {_segment},
        onSelectionChanged: (value) => setState(() => _segment = value.first),
      ),
      ControlDemoKind.checkbox => CheckboxListTile(
        title: const Text('启用辅助功能'),
        value: _checked,
        onChanged: (value) => setState(() => _checked = value ?? false),
      ),
      ControlDemoKind.radio => RadioGroup<String>(
        groupValue: _radioChoice,
        onChanged: (value) {
          if (value != null) setState(() => _radioChoice = value);
        },
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(value: 'A', title: Text('方案 A')),
            RadioListTile(value: 'B', title: Text('方案 B')),
          ],
        ),
      ),
      ControlDemoKind.floatingActionButton => SizedBox(
        height: 160,
        child: Align(
          alignment: Alignment.bottomRight,
          child: FloatingActionButton.extended(
            onPressed: () => _notify('FloatingActionButton'),
            icon: const Icon(Icons.add_rounded),
            label: const Text('添加'),
          ),
        ),
      ),
      ControlDemoKind.navigationBar => NavigationBar(
        selectedIndex: _index.clamp(0, 2).toInt(),
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: '首页'),
          NavigationDestination(
            icon: Icon(Icons.widgets_outlined),
            label: '控件',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: '设置',
          ),
        ],
      ),
      ControlDemoKind.navigationRail => SizedBox(
        height: 320,
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _index.clamp(0, 2).toInt(),
              onDestinationSelected: (value) => setState(() => _index = value),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  label: Text('首页'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.widgets_outlined),
                  label: Text('控件'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  label: Text('设置'),
                ),
              ],
            ),
            const Expanded(child: Center(child: Text('NavigationRail 内容区'))),
          ],
        ),
      ),
      ControlDemoKind.alertDialog => FilledButton.icon(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('确认操作'),
            content: const Text('这是标准 Material AlertDialog 测试。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('确认'),
              ),
            ],
          ),
        ),
        icon: const Icon(Icons.open_in_new_rounded),
        label: const Text('打开 AlertDialog'),
      ),
      ControlDemoKind.adaptiveActionMenu => AppAdaptiveActionMenu(
        semanticLabel: '动作菜单测试',
        entries: [
          AppActionMenuItem(
            label: '新建项目',
            icon: Icons.add_rounded,
            shortcut: 'Ctrl+N',
            onPressed: () => _notify('新建项目'),
          ),
          AppActionMenuItem(
            label: '打开',
            icon: Icons.folder_open_rounded,
            shortcut: 'Ctrl+O',
            onPressed: () => _notify('打开'),
          ),
          AppActionMenuItem(
            label: '收藏',
            icon: Icons.star_border_rounded,
            shortcut: 'Ctrl+Shift+F',
            onPressed: () => _notify('收藏'),
          ),
          AppActionMenuItem(
            label: '重命名',
            icon: Icons.drive_file_rename_outline_rounded,
            shortcut: 'F2',
            onPressed: () => _notify('重命名'),
          ),
          AppActionMenuItem(
            label: '复制路径',
            icon: Icons.content_copy_rounded,
            shortcut: 'Ctrl+Shift+C',
            onPressed: () => _notify('复制路径'),
          ),
          const AppActionMenuDivider(),
          AppActionSubmenu(
            label: '移动到',
            icon: Icons.drive_file_move_outline,
            entries: [
              AppActionMenuItem(
                label: '收藏夹',
                icon: Icons.star_outline_rounded,
                onPressed: () => _notify('移动到收藏夹'),
              ),
              AppActionMenuItem(
                label: '项目资料',
                icon: Icons.folder_outlined,
                onPressed: () => _notify('移动到项目资料'),
              ),
              AppActionMenuItem(
                label: '归档',
                icon: Icons.archive_outlined,
                onPressed: () => _notify('移动到归档'),
              ),
            ],
          ),
          AppActionSubmenu(
            itemKey: const ValueKey('catalog-action-submenu'),
            label: '导出为',
            icon: Icons.ios_share_rounded,
            entries: [
              AppActionMenuItem(
                itemKey: const ValueKey('catalog-action-submenu-png'),
                label: 'PNG',
                icon: Icons.image_outlined,
                onPressed: () => _notify('导出 PNG'),
              ),
              AppActionMenuItem(
                itemKey: const ValueKey('catalog-action-submenu-json'),
                label: 'JSON',
                icon: Icons.data_object_rounded,
                onPressed: () => _notify('导出 JSON'),
              ),
            ],
          ),
          AppActionSubmenu(
            label: '分享',
            icon: Icons.share_outlined,
            entries: [
              AppActionMenuItem(
                label: '复制链接',
                icon: Icons.link_rounded,
                onPressed: () => _notify('复制分享链接'),
              ),
              AppActionMenuItem(
                label: '生成二维码',
                icon: Icons.qr_code_2_rounded,
                onPressed: () => _notify('生成分享二维码'),
              ),
            ],
          ),
          const AppActionMenuDivider(),
          AppActionMenuItem(
            label: '删除',
            icon: Icons.delete_outline_rounded,
            shortcut: 'Delete',
            destructive: true,
            onPressed: () => _notify('删除'),
          ),
        ],
        builder: (context, showMenu) => FilledButton.tonalIcon(
          onPressed: showMenu,
          icon: const Icon(Icons.more_horiz_rounded),
          label: const Text('打开自有菜单'),
        ),
      ),
      ControlDemoKind.anchoredDropdown => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAnchoredDropdown<String>(
            key: const ValueKey('catalog-owned-dropdown'),
            triggerKey: const ValueKey('catalog-owned-dropdown-trigger'),
            value: _dropdownChoice,
            label: '展示方式',
            items: const [
              AppDropdownItem(value: '紧凑', label: '紧凑'),
              AppDropdownItem(value: '标准', label: '标准'),
              AppDropdownItem(value: '宽松', label: '宽松'),
            ],
            onSelected: (value) => setState(() => _dropdownChoice = value),
          ),
          const SizedBox(height: 16),
          Text(
            '当前选择：$_dropdownChoice',
            key: const ValueKey('catalog-dropdown-value'),
          ),
        ],
      ),
      ControlDemoKind.materialDialog => FilledButton.icon(
        onPressed: () async {
          final value = await showAppMaterialNameDialog(context);
          if (mounted && value != null) _notify('输入：$value');
        },
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('打开自有弹窗'),
      ),
      ControlDemoKind.categoryBar => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppCategoryBar(
            labels: const ['控件', '布局', '动效', '平台'],
            selectedIndex: _category,
            onSelected: (value) => setState(() => _category = value),
          ),
          const SizedBox(height: 24),
          Text('当前分类：${['控件', '布局', '动效', '平台'][_category]}'),
        ],
      ),
      ControlDemoKind.adaptiveConversationSidebar =>
        AppAdaptiveConversationSidebar.project(
          title: '工作区',
          subtitle: 'chat / project 两种形态共用一个组件',
          titleOnly: true,
          selectedId: _conversationSidebarSelectedId,
          onSelected: (value) =>
              setState(() => _conversationSidebarSelectedId = value),
          topActions: [
            IconButton.filledTonal(
              tooltip: '新增',
              onPressed: () {},
              icon: const Icon(Icons.add_rounded),
            ),
          ],
          groups: const [
            AppConversationSidebarGroup(
              id: 'workspace',
              title: '工程项目',
              subtitle: '单项目直接展示标题，无需展开组头',
              icon: Icons.forum_rounded,
              items: [
                AppConversationSidebarItem(
                  id: 'design',
                  title: '组件设计',
                  subtitle: '可复用组件与动效',
                  icon: Icons.auto_awesome_rounded,
                ),
                AppConversationSidebarItem(
                  id: 'release',
                  title: '发布检查',
                  subtitle: '构建、签名、GitHub Release',
                  icon: Icons.rocket_launch_rounded,
                ),
                AppConversationSidebarItem(
                  id: 'template',
                  title: '标准模板',
                  subtitle: '自动更新 manifest',
                ),
                AppConversationSidebarItem(
                  id: 'runtime',
                  title: '运行时',
                  subtitle: 'DPI / Acrylic / title bar',
                ),
              ],
            ),
          ],
          detailBuilder: (context, item) {
            final theme = Theme.of(context);
            final scheme = theme.colorScheme;
            return Center(
              key: const ValueKey('app-conversation-demo-detail'),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.subtitle ?? '详情页面自动遵循顶栏安全区和返回按钮规范',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ControlDemoKind.liquidGlassBottomBar => AppLiquidGlassPage(
        body: ListView.builder(
          padding: const EdgeInsets.only(bottom: 100),
          itemCount: 24,
          itemBuilder: (context, index) => ListTile(
            tileColor: index.isEven
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.tertiaryContainer,
            leading: const Icon(Icons.layers_outlined),
            title: Text('实时背景内容 ${index + 1}'),
            subtitle: const Text('滚动内容穿过底栏，观察真实折射'),
          ),
        ),
        bottomNavigationBar: AppLiquidGlassBottomBar(
          destinations: const [
            AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
            AppDestination(
              '搜索',
              Icons.search_rounded,
              Icons.saved_search_rounded,
            ),
            AppDestination(
              '设置',
              Icons.settings_outlined,
              Icons.settings_rounded,
            ),
          ],
          selectedIndex: _index.clamp(0, 2).toInt(),
          onDestinationSelected: (value) => setState(() => _index = value),
        ),
      ),
      ControlDemoKind.wavyProgressIndicator => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('线性 · 不确定进度'),
          const SizedBox(height: 12),
          const AppWavyProgressIndicator.linear(semanticsLabel: '线性波浪加载中'),
          const SizedBox(height: 28),
          const Text('线性 · 确定进度'),
          const SizedBox(height: 12),
          AppWavyProgressIndicator.linear(
            value: _slider,
            semanticsLabel: '线性波浪进度',
          ),
          const SizedBox(height: 28),
          const Text('圆形 · 不确定 / 确定进度'),
          const SizedBox(height: 12),
          Row(
            children: [
              const AppWavyProgressIndicator.circular(
                semanticsLabel: '圆形波浪加载中',
              ),
              const SizedBox(width: 28),
              AppWavyProgressIndicator.circular(
                value: _slider,
                semanticsLabel: '圆形波浪进度',
              ),
            ],
          ),
        ],
      ),
      ControlDemoKind.adaptiveNavigation => SizedBox(
        height: 420,
        child: AppAdaptiveNavigationBar(
          destinations: const [
            AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
            AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
            AppDestination(
              '设置',
              Icons.settings_outlined,
              Icons.settings_rounded,
            ),
          ],
          selectedIndex: _index.clamp(0, 2).toInt(),
          onDestinationSelected: (value) => setState(() => _index = value),
          child: Center(
            child: Text(
              '当前目的地：${['首页', '控件', '设置'][_index.clamp(0, 2).toInt()]}',
            ),
          ),
        ),
      ),
      ControlDemoKind.sidebarLayout => const SizedBox.shrink(),
      ControlDemoKind.sidebarMasterDetail => const SizedBox.shrink(),
      ControlDemoKind.adaptiveMasterDetail => const SizedBox.shrink(),
      ControlDemoKind.independentPageTransition => const SizedBox.shrink(),
      ControlDemoKind.responsiveGrid => const _ResponsiveGridDemo(),
      ControlDemoKind.dynamicIslandMessage => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: AppDynamicIslandMessage(
              controller: _dynamicIslandController,
              onTap: _dynamicIslandController.dismiss,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                key: const ValueKey('show-dynamic-island-preview'),
                onPressed: _showDynamicIslandPreview,
                icon: const Icon(Icons.animation_rounded),
                label: const Text('应用内预览'),
              ),
              FilledButton.tonalIcon(
                key: const ValueKey('show-dynamic-island-external'),
                onPressed: _showDynamicIslandExternal,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('应用外显示'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  _dynamicIslandController.dismiss();
                  await _dynamicIslandPlatform.hideExternal();
                },
                icon: const Icon(Icons.close_rounded),
                label: const Text('关闭'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _dynamicIslandExternalStatus,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(
            '共享基线：120×27 → 330×82；窗口宽/高/圆角使用 WinIsland 同参数 spring，内容 220ms 进入、280ms 退出。文字固定按最终 330×82 排版，不随容器缩放。',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
      ControlDemoKind.circularCapacityIndicator => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppCircularCapacityIndicator(
            progress: _capacityProgress,
            title: '存储空间',
            semanticsLabel: '存储空间容量',
            size: 184,
            strokeWidth: 14,
          ),
          const SizedBox(height: 28),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSliderOverlay(
                  child: Slider(
                    key: const ValueKey('capacity-progress-slider'),
                    value: _capacityProgress,
                    label: '${(_capacityProgress * 100).round()}%',
                    onChanged: (value) =>
                        setState(() => _capacityProgress = value),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      '已使用 ${(_capacityProgress * 100).round()}%',
                      key: const ValueKey('capacity-progress-readout'),
                    ),
                    const Spacer(),
                    Text(
                      '${(128 * _capacityProgress).toStringAsFixed(1)} GB / 128 GB',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ControlDemoKind.pagedProjectList => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              Text(
                '共 ${_demoProjects.length} 个项目',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SegmentedButton<int>(
                key: const ValueKey('paged-project-page-size'),
                segments: const [
                  ButtonSegment(value: 4, label: Text('每页 4')),
                  ButtonSegment(value: 6, label: Text('每页 6')),
                  ButtonSegment(value: 8, label: Text('每页 8')),
                ],
                selected: {_projectPageSize},
                onSelectionChanged: (value) => setState(() {
                  _projectPageSize = value.first;
                  _projectPage = 1;
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 560,
            child: AppPagedProjectList<(String, String, IconData)>(
              key: const ValueKey('paged-project-list-demo'),
              items: _demoProjects,
              pageSize: _projectPageSize,
              currentPage: _projectPage,
              onPageChanged: (value) => setState(() => _projectPage = value),
              itemExtent: 144,
              minItemWidth: 220,
              maxItemWidth: 300,
              spacing: 14,
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
              itemBuilder: (context, project, index) {
                final colors = Theme.of(context).colorScheme;
                return Material(
                  key: ValueKey('paged-project-item-$index'),
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: .42),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _notify('打开 ${project.$1}'),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(project.$3, color: colors.primary),
                              const Spacer(),
                              Text(
                                '#${index + 1}',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            project.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            project.$2,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      ControlDemoKind.customPaintedSignalControl => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppCustomPaintedSignalControl(
            progress: _slider,
            label: '同步进度',
            valueLabel: '${(_slider * 100).round()}%',
          ),
          const SizedBox(height: 20),
          AppSliderOverlay(
            child: Slider(
              value: _slider,
              label: '${(_slider * 100).round()}%',
              onChanged: (value) => setState(() => _slider = value),
            ),
          ),
        ],
      ),
      ControlDemoKind.adaptiveMultiSelectActionBar => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              OutlinedButton(
                onPressed: () => setState(
                  () =>
                      _selectedCount = (_selectedCount - 1).clamp(0, 6).toInt(),
                ),
                child: const Text('-1'),
              ),
              const SizedBox(width: 12),
              Text('已选 $_selectedCount / 6'),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => setState(
                  () =>
                      _selectedCount = (_selectedCount + 1).clamp(0, 6).toInt(),
                ),
                child: const Text('+1'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppAdaptiveMultiSelectActionBar(
            selectedCount: _selectedCount,
            totalCount: 6,
            onToggleSelectAll: () =>
                setState(() => _selectedCount = _selectedCount == 6 ? 0 : 6),
            actions: [
              AppMultiSelectAction(
                label: '复制',
                icon: Icons.copy_rounded,
                onPressed: () => _notify('复制'),
              ),
              AppMultiSelectAction(
                label: '移动',
                icon: Icons.drive_file_move_outline,
                onPressed: () => _notify('移动'),
              ),
              AppMultiSelectAction(
                label: '删除',
                icon: Icons.delete_outline_rounded,
                destructive: true,
                onPressed: () => _notify('删除'),
              ),
            ],
          ),
        ],
      ),
      ControlDemoKind.pinnedMultiSelectLayout => SizedBox(
        height: 340,
        child: AppPinnedMultiSelectLayout(
          selectedCount: _selectedCount,
          totalCount: 6,
          onToggleSelectAll: () =>
              setState(() => _selectedCount = _selectedCount == 6 ? 0 : 6),
          actions: [
            AppMultiSelectAction(
              label: '复制',
              icon: Icons.copy_rounded,
              onPressed: () => _notify('复制'),
            ),
            AppMultiSelectAction(
              label: '删除',
              icon: Icons.delete_outline_rounded,
              destructive: true,
              onPressed: () => _notify('删除'),
            ),
          ],
          child: Center(
            child: FilledButton.tonal(
              onPressed: () =>
                  setState(() => _selectedCount = _selectedCount == 0 ? 2 : 0),
              child: Text(_selectedCount == 0 ? '选择 2 项' : '清空选择'),
            ),
          ),
        ),
      ),
      ControlDemoKind.contentPageSwitcher => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('页面 A')),
              ButtonSegment(value: true, label: Text('页面 B')),
            ],
            selected: {_alternateContent},
            onSelectionChanged: (value) =>
                setState(() => _alternateContent = value.first),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 160,
            child: AppContentPageSwitcher(
              child: Center(
                key: ValueKey(_alternateContent),
                child: Text(_alternateContent ? '页面 B' : '页面 A'),
              ),
            ),
          ),
        ],
      ),
      ControlDemoKind.pageHeader => const AppPageHeader(
        title: '页面标题',
        subtitle: '副标题直接说明当前页面用途',
        actions: [
          IconButton(
            onPressed: null,
            tooltip: '示例操作',
            icon: Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
      ControlDemoKind.seamlessCard => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: AppSeamlessCard(
            semanticLabel: '把源卡片变成目标卡片',
            presentation: AppSeamlessCardPresentation.card,
            targetBorderRadius: BorderRadius.circular(24),
            targetRectBuilder: (context, sourceRect) {
              final size = MediaQuery.sizeOf(context);
              final width = (size.width - 48).clamp(1.0, 420.0).toDouble();
              final height = (size.height - 160).clamp(180.0, 260.0).toDouble();
              final left = size.width >= 760 ? size.width - width - 24 : 24.0;
              final top = ((size.height - height) / 2)
                  .clamp(24.0, size.height)
                  .toDouble();
              return Rect.fromLTWH(left, top, width, height);
            },
            child: Container(
              key: const ValueKey('seamless-card-source'),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                children: [
                  Icon(Icons.bubble_chart_outlined, size: 34),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('点击变成另一张卡片'),
                        SizedBox(height: 4),
                        Text('同一个 Surface 沿真实几何移动到目标卡片位置，文字不参与缩放。'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            expandedBuilder: (context, dismiss) => Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bubble_chart_rounded, size: 36),
                      const SizedBox(width: 12),
                      Text(
                        '无缝卡片详情',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: dismiss,
                        tooltip: '关闭',
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '这里使用无 scrim 的卡片模式：源卡片直接变成新的目标卡片。源内容保持原字号，目标内容按最终卡片尺寸提前排版，再通过淡入与轻微位移完成文字交接。',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ControlDemoKind.toast => const SizedBox.shrink(),
      ControlDemoKind.webPage => const AppWebPage(),
    };
  }
}

class _StandardCompactDetailHost extends StatefulWidget {
  const _StandardCompactDetailHost({
    required this.breakpoint,
    required this.onBecameWide,
    required this.child,
  });

  final double breakpoint;
  final VoidCallback onBecameWide;
  final Widget child;

  @override
  State<_StandardCompactDetailHost> createState() =>
      _StandardCompactDetailHostState();
}

class _StandardCompactDetailHostState
    extends State<_StandardCompactDetailHost> {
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

class _IndependentTransitionDetailPage extends StatelessWidget {
  const _IndependentTransitionDetailPage();

  @override
  Widget build(BuildContext context) {
    return _componentPage(
      header: const AppPageHeader(
        key: ValueKey('component-page-standard-header'),
        title: '独立页面详情',
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '返回时不是机械倒放：前景快速右移并淡出，底层页面从 -0.16W 在 300ms 内恢复。',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('返回'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StandardMasterPane extends StatelessWidget {
  const _StandardMasterPane({
    required this.selectedIndex,
    required this.onBack,
    required this.onSelected,
  });

  final int selectedIndex;
  final VoidCallback onBack;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = ['项目 1', '项目 2', '项目 3', '项目 4', '项目 5'];
    return SafeArea(
      child: Column(
        key: const ValueKey('standard-master-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '标准主从 · 主列表',
            subtitle: '紧凑屏为独立主页面；选择后进入从页面',
            onBack: onBack,
          ),

          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => AppMasterDetailSelectionTile(
                key: ValueKey('standard-master-item-$index'),
                selected: selectedIndex == index,
                leading: const Icon(Icons.folder_outlined),
                title: Text(items[index]),
                subtitle: Text('章节 ${index + 1}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onSelected(index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StandardDetailPane extends StatelessWidget {
  const _StandardDetailPane({required this.selectedIndex, this.onBack});

  final int selectedIndex;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          key: const ValueKey('standard-detail-pane-content'),
          children: [
            _MasterDetailPaneHeader(
              title: '标准主从 · 项目 ${selectedIndex + 1}',
              subtitle: '从页面可独立进入/返回；宽屏时与主列表并列',
              onBack: onBack,
              owned: true,
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                children: [
                  Text(
                    '两侧 pane 背景均从窗口顶部延伸，标题位于各自 pane 内部。',
                    key: const ValueKey('standard-master-detail-top-rule'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 20),
                  for (var index = 0; index < 8; index++)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text('内容章节 ${index + 1}'),
                      subtitle: const Text('标准主从可承载子列表，也可承载列表项目的详细内容。'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarContextPane extends StatelessWidget {
  const _SidebarContextPane({
    required this.selectedIndex,
    required this.onBack,
    required this.onSelected,
  });

  final int selectedIndex;
  final VoidCallback onBack;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        key: const ValueKey('sidebar-context-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '侧边栏主从 · 列表',
            subtitle: '持续存在的目录 / 分类 / 工作区上下文',
            onBack: onBack,
            owned: true,
          ),

          Expanded(
            child: ListView.builder(
              itemCount: 8,
              itemBuilder: (context, index) => ListTile(
                selected: selectedIndex == index,
                leading: Icon(
                  index.isEven
                      ? Icons.workspaces_outline
                      : Icons.settings_outlined,
                ),
                title: Text('工作区 ${index + 1}'),
                subtitle: const Text('右侧保持同一个详细内容页面'),
                onTap: () => onSelected(index),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarDetailPane extends StatelessWidget {
  const _SidebarDetailPane({
    required this.selectedIndex,
    required this.sidebarExpanded,
    required this.onToggleSidebar,
  });

  final int selectedIndex;
  final bool sidebarExpanded;
  final VoidCallback onToggleSidebar;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        key: const ValueKey('sidebar-detail-pane-content'),
        children: [
          _MasterDetailPaneHeader(
            title: '详细内容 · 工作区 ${selectedIndex + 1}',
            subtitle: '左侧列表可展开/收起，右侧持续保持主要工作区',
            onMenu: onToggleSidebar,
            menuExpanded: sidebarExpanded,
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 36),
              children: [
                Text(
                  '第二种主从：左侧列表 + 右侧详细内容。背景从顶部开始，不放在公共标题下方。',
                  key: const ValueKey('sidebar-master-detail-top-rule'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                for (var index = 0; index < 7; index++) ...[
                  Text(
                    '详细分区 ${index + 1}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '这里模拟表单、说明、编辑器、预览等丰富详情内容；切换左侧项目不会把详情区当成第二个列表路由。',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MasterDetailPaneHeader extends StatelessWidget {
  const _MasterDetailPaneHeader({
    required this.title,
    required this.subtitle,
    this.onBack,
    this.onMenu,
    this.menuExpanded = false,
    this.owned = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onMenu;
  final bool menuExpanded;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final leading = onBack != null
        ? AppAutoPageBackButton(onPressed: onBack)
        : onMenu != null
        ? IconButton(
            key: const ValueKey('sidebar-master-detail-menu'),
            onPressed: onMenu,
            tooltip: menuExpanded ? '收起侧边栏' : '展开侧边栏',
            icon: Icon(
              menuExpanded ? Icons.menu_open_rounded : Icons.menu_rounded,
            ),
          )
        : null;
    return AppMasterDetailPaneHeader(
      title: title,
      subtitle: subtitle,
      leading: leading,
      actions: owned
          ? const [
              Padding(
                padding: EdgeInsets.only(right: 8),
                child: _OwnedTestBadge(),
              ),
            ]
          : const [],
    );
  }
}

class _FullPageInlineHeader extends StatelessWidget {
  const _FullPageInlineHeader({required this.definition, required this.onBack});

  final ControlDefinition definition;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return AppPageHeader(
      title: definition.title,
      leading: AppAutoPageBackButton(onPressed: onBack),
      actions: definition.owned ? const [_OwnedTestBadge()] : const [],
    );
  }
}

class _DemoPanel extends StatelessWidget {
  const _DemoPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );
  }
}

class _ResponsiveGridDemo extends StatefulWidget {
  const _ResponsiveGridDemo();

  @override
  State<_ResponsiveGridDemo> createState() => _ResponsiveGridDemoState();
}

class _ResponsiveGridDemoState extends State<_ResponsiveGridDemo> {
  bool _typedSizes = true;
  double _articleWidth = 380;
  static const _sizes = [
    AppResponsiveGridItemSizing(
      minWidth: 180,
      preferredWidth: 210,
      maxWidth: 260,
      height: 112,
    ),
    AppResponsiveGridItemSizing(
      minWidth: 300,
      preferredWidth: 380,
      maxWidth: 520,
      height: 180,
      flex: 2,
    ),
    AppResponsiveGridItemSizing(
      minWidth: 260,
      preferredWidth: 320,
      maxWidth: 440,
      aspectRatio: 16 / 9,
    ),
  ];
  static const _labels = ['紧凑状态', '文章卡片', '横向媒体'];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('统一尺寸')),
            ButtonSegment(value: true, label: Text('按卡片类型')),
          ],
          selected: {_typedSizes},
          onSelectionChanged: (values) =>
              setState(() => _typedSizes = values.single),
        ),
        const SizedBox(height: 16),
        if (_typedSizes) ...[
          Text('文章建议宽度 ${_articleWidth.round()} dp'),
          AppSliderOverlay(
            child: Slider(
              key: const ValueKey('grid-preferred-width'),
              value: _articleWidth,
              min: 300,
              max: 520,
              divisions: 22,
              label: '${_articleWidth.round()} dp',
              onChanged: (value) => setState(() => _articleWidth = value),
            ),
          ),
        ],
        SizedBox(
          height: 420,
          child: AppResponsiveGrid(
            itemCount: 8,
            itemExtent: 112,
            scaleWithText: true,
            padding: const EdgeInsets.all(8),
            itemSizingBuilder: _typedSizes
                ? (_, index) => index % _sizes.length == 1
                      ? AppResponsiveGridItemSizing(
                          minWidth: 300,
                          preferredWidth: _articleWidth,
                          maxWidth: 520,
                          height: 180,
                          flex: 2,
                        )
                      : _sizes[index % _sizes.length]
                : null,
            itemBuilder: (context, index) {
              return LayoutBuilder(
                builder: (context, constraints) => Card(
                  key: ValueKey('sized-grid-demo-card-$index'),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_labels[index % _labels.length]} ${index + 1}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '实际宽度 ${constraints.maxWidth.toStringAsFixed(0)} dp',
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OwnedTestBadge extends StatelessWidget {
  const _OwnedTestBadge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.tertiary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '自有',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: colors.onTertiary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DemoVideoPreview extends StatelessWidget {
  const _DemoVideoPreview();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.tertiary,
            Theme.of(context).colorScheme.secondary,
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.movie_filter_rounded,
          size: 84,
          color: Colors.white70,
        ),
      ),
    );
  }
}

class _DemoImagePreview extends StatelessWidget {
  const _DemoImagePreview();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.25),
          radius: 1.25,
          colors: [colors.tertiary, colors.primary, colors.secondary],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Align(
            alignment: Alignment(0.55, -0.35),
            child: Icon(
              Icons.wb_sunny_rounded,
              size: 74,
              color: Colors.white70,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: .44,
              widthFactor: 1,
              child: CustomPaint(painter: _DemoMountainPainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoMountainPainter extends CustomPainter {
  const _DemoMountainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .55);
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width * .24, size.height * .38)
      ..lineTo(size.width * .43, size.height * .74)
      ..lineTo(size.width * .66, size.height * .2)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DemoMountainPainter oldDelegate) => false;
}

class _DemoMusicCover extends StatelessWidget {
  const _DemoMusicCover();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: SweepGradient(
          colors: [
            colors.primary,
            colors.tertiary,
            colors.secondary,
            colors.primary,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.surface.withValues(alpha: .82),
          ),
          child: Icon(
            Icons.graphic_eq_rounded,
            size: 46,
            color: colors.primary,
          ),
        ),
      ),
    );
  }
}

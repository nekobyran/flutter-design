import 'package:flutter/material.dart';

import 'app_motion.dart';

enum AppMotionScene {
  connectedSurface,
  adaptiveNavigation,
  dockLauncher,
  windowWorkspace,
  controlCenter,
  wallpaperCarousel,
  pageTab,
  detachableSession,
}

@immutable
class AppMotionSceneDefinition {
  const AppMotionSceneDefinition({
    required this.scene,
    required this.title,
    required this.description,
    required this.icon,
    required this.spec,
    required this.enterOffset,
    required this.enterScale,
  });

  final AppMotionScene scene;
  final String title;
  final String description;
  final IconData icon;
  final AppMotionSpec spec;
  final Offset enterOffset;
  final double enterScale;
}

abstract final class AppMotionScenes {
  static const definitions = <AppMotionSceneDefinition>[
    AppMotionSceneDefinition(
      scene: AppMotionScene.connectedSurface,
      title: 'Connected popup / menu / dialog',
      description: '从触发源连接展开，effect 与空间进度分层；Surface 始终独立可读。',
      icon: Icons.open_in_new_rounded,
      spec: AppMotionTokens.connectedModal,
      enterOffset: Offset(0, 18),
      enterScale: .94,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.adaptiveNavigation,
      title: 'Adaptive sidebar / bottom bar',
      description: '同一导航状态跨横竖屏切换，高亮轨迹连续且可中断。',
      icon: Icons.view_sidebar_rounded,
      spec: AppMotionTokens.navigationIndicator,
      enterOffset: Offset(-18, 0),
      enterScale: .98,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.dockLauncher,
      title: 'Dock / launcher',
      description: '出现、聚焦、悬停和启动应用复用可中断且有界的 emphasized curve。',

      icon: Icons.apps_rounded,
      spec: AppMotionTokens.dockLauncher,
      enterOffset: Offset(0, 14),
      enterScale: .88,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.windowWorkspace,
      title: 'Window / workspace',
      description: 'open/close/move/resize/overview 与 card 让位共享 scene 进度。',
      icon: Icons.window_rounded,
      spec: AppMotionTokens.workspaceMorph,
      enterOffset: Offset(20, 12),
      enterScale: .92,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.controlCenter,
      title: 'Settings / control center / OSD',
      description: 'Connected modal + stagger；次级内容延迟，不在每帧重排。',
      icon: Icons.tune_rounded,
      spec: AppMotionTokens.staggeredContent,
      enterOffset: Offset(0, 20),
      enterScale: .96,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.wallpaperCarousel,
      title: 'Wallpaper / theme carousel',
      description: '缩略图位移、选中态、背景 crossfade + 轻微 scale。',
      icon: Icons.wallpaper_rounded,
      spec: AppMotionTokens.wallpaperCrossfade,
      enterOffset: Offset(24, 0),
      enterScale: 1.03,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.pageTab,
      title: 'Page / tab / startup / loading',
      description: '页面与标签切换、启动和空状态使用稳定容器与轻量 effect。',
      icon: Icons.tab_rounded,
      spec: AppMotionTokens.navigationContent,
      enterOffset: Offset(18, 0),
      enterScale: .99,
    ),
    AppMotionSceneDefinition(
      scene: AppMotionScene.detachableSession,
      title: 'Drag-out → reattach',
      description: '窗口分离、来源移除与 reattach 保持 session identity 与连续进度。',
      icon: Icons.call_split_rounded,
      spec: AppMotionTokens.detachableTransition,
      enterOffset: Offset(30, -10),
      enterScale: .95,
    ),
  ];

  static AppMotionSceneDefinition of(AppMotionScene scene) =>
      definitions.firstWhere((item) => item.scene == scene);
}

/// Small reusable scene preview used by the demo/test catalog. It deliberately
/// keeps text/content as an AnimatedBuilder child so spatial/effect frames do
/// not rebuild the content subtree.
class AppMotionSceneDemo extends StatefulWidget {
  const AppMotionSceneDemo({
    super.key,
    required this.scene,
    this.initiallyOpen = false,
  });

  final AppMotionScene scene;
  final bool initiallyOpen;

  @override
  State<AppMotionSceneDemo> createState() => _AppMotionSceneDemoState();
}

class _AppMotionSceneDemoState extends State<AppMotionSceneDemo>
    with SingleTickerProviderStateMixin {
  late final AppMotionSceneDefinition _definition;
  late final AppMotionController _motion;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _definition = AppMotionScenes.of(widget.scene);
    _open = widget.initiallyOpen;
    _motion = AppMotionController(
      vsync: this,
      spec: _definition.spec,
      initialValue: _open ? 1 : 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion.reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _toggle() {
    _open = !_open;
    _motion.retarget(_open ? 1 : 0);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final staticContent = Row(
      children: [
        Icon(_definition.icon, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _definition.title,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                _definition.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      button: true,
      label: _definition.title,
      child: InkWell(
        key: ValueKey('motion-scene-${widget.scene.name}'),
        borderRadius: BorderRadius.circular(18),
        splashFactory: MediaQuery.disableAnimationsOf(context)
            ? NoSplash.splashFactory
            : null,
        highlightColor: MediaQuery.disableAnimationsOf(context)
            ? Colors.transparent
            : null,
        onTap: _toggle,

        child: AnimatedBuilder(
          animation: _motion,
          child: staticContent,
          builder: (context, child) {
            final channels = _motion.channels;
            final spatial = channels.spatial;
            final effects = channels.effects;
            final offset = spatial.lerpOffset(
              _definition.enterOffset,
              Offset.zero,
            );
            final scale = spatial.lerpScale(_definition.enterScale, 1);
            final radius = spatial.lerpRadius(28, 18);
            final opacity = effects.lerp(.62, 1);
            final shadow = effects.lerpShadow(0, 10);

            return Transform.translate(
              offset: offset,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: Opacity(
                  opacity: opacity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(radius),
                      boxShadow: [
                        if (shadow > .1)
                          BoxShadow(
                            blurRadius: shadow,
                            color: scheme.shadow.withValues(alpha: .14),
                          ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: child,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../motion/app_motion_scene.dart';
import '../../shared/widgets/app_dynamic_island_message.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_sidebar_layout.dart';
import '../../shared/widgets/app_toast.dart';
import '../catalog/control_catalog.dart';
import '../catalog/control_test_page.dart';
import '../catalog/showcase_catalog.dart';

class AnimationPage extends StatefulWidget {
  const AnimationPage({super.key});

  @override
  State<AnimationPage> createState() => _AnimationPageState();
}

class _AnimationPageState extends State<AnimationPage> {
  final AppDynamicIslandMessageController _dynamicIslandController =
      AppDynamicIslandMessageController();

  @override
  void dispose() {
    _dynamicIslandController.dispose();
    super.dispose();
  }

  void _showDynamicIslandPreview() {
    _dynamicIslandController.show(
      const AppDynamicIslandMessageData(
        appName: 'Luma UI Lab',
        title: '灵动岛消息',
        message: '120×27 连续变形成 330×82，正文按最终尺寸排版。',
      ),
    );
  }

  Future<void> _showMaterialDialogDemo() async {
    final result = await showAppMaterialNameDialog(context);
    if (!mounted || result == null) return;
    AppToastScope.of(context).show(message: '已创建“$result”');
  }

  @override
  Widget build(BuildContext context) {
    final entries = <_AnimationCatalogEntry>[
      const _AnimationCatalogEntry.dynamicIsland(),
      const _AnimationCatalogEntry.materialDialog(),
      for (final definition in controlCatalogForArea(
        ControlShowcaseArea.animation,
      ))
        if (definition.id != 'app-dynamic-island-message' &&
            definition.id != 'app-material-dialog')
          _AnimationCatalogEntry.fromDefinition(definition),
      const _AnimationCatalogEntry(
        id: 'motion-scenes',
        icon: Icons.auto_awesome_rounded,
        title: '统一 Motion 场景目录',
        englishName: 'AppMotionScenes',
        subtitle: '八类场景共享 MotionSpec、控制器与 MorphProgress，可中断重定向',
        pageBuilder: _buildMotionScenesPage,
      ),
      const _AnimationCatalogEntry(
        id: 'sidebar-motion',
        icon: Icons.view_sidebar_outlined,
        title: '侧边栏展开 / 收起',
        englishName: 'AppSidebarLayout',
        subtitle: '稳定标题下，侧边栏移动 0.5W、正文移动 1.0W 的视差运动',
        pageBuilder: _buildSidebarMotionPage,
      ),
    ];

    return Column(
      children: [
        const AppPageHeader(
          title: '动画',
          subtitle: '页面、容器、弹窗、灵动岛、侧边栏与通知动效；全部支持减少动态效果',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: _DynamicIslandFeatureCard(
            controller: _dynamicIslandController,
            onPlay: _showDynamicIslandPreview,
          ),
        ),
        Expanded(
          child: ShowcaseCatalogGrid(
            gridKey: const ValueKey('animation-catalog-grid'),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              if (entry.id == 'material-dialog') {
                return _MaterialDialogCatalogCard(
                  onShow: _showMaterialDialogDemo,
                  onOpen: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(builder: entry.pageBuilder),
                  ),
                );
              }
              return ShowcaseCatalogCard(
                cardKey: ValueKey('animation-card-${entry.id}'),
                icon: entry.icon,
                title: entry.title,
                englishName: entry.englishName,
                subtitle: entry.subtitle,
                owned: entry.owned,
                actionLabel: '播放动画',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: entry.pageBuilder),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AnimationCatalogEntry {
  const _AnimationCatalogEntry({
    required this.id,
    required this.icon,
    required this.title,
    this.englishName,
    required this.subtitle,
    required this.pageBuilder,
    this.owned = true,
  });

  const _AnimationCatalogEntry.dynamicIsland()
    : id = 'dynamic-island',
      icon = Icons.sensors_rounded,
      title = '灵动岛消息动画',
      englishName = 'AppDynamicIslandMessage',
      subtitle = '紧凑态可直接触发并连续变形成消息态',
      pageBuilder = _buildDynamicIslandPage,
      owned = true;

  const _AnimationCatalogEntry.materialDialog()
    : id = 'material-dialog',
      icon = Icons.web_asset_rounded,
      title = '自有 Material 弹窗动画',
      englishName = 'showAppMaterialDialog',
      subtitle = '进入 0.80→1.00 放大 + 淡入；退出只淡出',
      pageBuilder = _buildMaterialDialogPage,
      owned = true;

  factory _AnimationCatalogEntry.fromDefinition(ControlDefinition definition) {
    return _AnimationCatalogEntry(
      id: definition.id,
      icon: definition.icon,
      title: definition.title,
      englishName: definition.englishName,
      subtitle: definition.subtitle,
      owned: definition.owned,
      pageBuilder: (_) => ControlTestPage(definition: definition),
    );
  }

  final String id;
  final IconData icon;
  final String title;
  final String? englishName;
  final String subtitle;
  final bool owned;
  final WidgetBuilder pageBuilder;
}

class _MaterialDialogCatalogCard extends StatelessWidget {
  const _MaterialDialogCatalogCard({
    required this.onShow,
    required this.onOpen,
  });

  final VoidCallback onShow;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('animation-card-material-dialog'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.web_asset_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const Spacer(),
                  const ShowcaseCatalogBadge(
                    key: ValueKey('owned-control-badge'),
                    label: '自有',
                    foregroundColor: 'tertiary',
                  ),
                ],
              ),
              const Spacer(),
              Text(
                '自有 Material 弹窗动画',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'showAppMaterialDialog',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '进入 0.80→1.00 放大 + 淡入；退出只淡出',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                key: const ValueKey('animation-material-dialog-trigger'),
                onPressed: onShow,
                icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                label: const Text('新建项目'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicIslandFeatureCard extends StatelessWidget {
  const _DynamicIslandFeatureCard({
    required this.controller,
    required this.onPlay,
  });

  final AppDynamicIslandMessageController controller;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('animation-dynamic-island-feature'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sensors_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '灵动岛实时预览',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const ShowcaseCatalogBadge(
                  key: ValueKey('owned-control-badge'),
                  label: '自有',
                  foregroundColor: 'tertiary',
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: AppDynamicIslandMessageMotion.previewCanvasSize.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final preview = SizedBox(
                    width:
                        AppDynamicIslandMessageMotion.previewCanvasSize.width,
                    height:
                        AppDynamicIslandMessageMotion.previewCanvasSize.height,
                    child: AppDynamicIslandMessage(
                      controller: controller,
                      onTap: controller.dismiss,
                    ),
                  );
                  if (constraints.maxWidth >=
                      AppDynamicIslandMessageMotion.previewCanvasSize.width) {
                    return Center(child: preview);
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: preview,
                  );
                },
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton.filledTonal(
                key: const ValueKey('animation-dynamic-island-trigger'),
                onPressed: onPlay,
                tooltip: '播放灵动岛消息',
                icon: const Icon(Icons.play_arrow_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _buildDynamicIslandPage(BuildContext context) {
  return const _DynamicIslandAnimationPage();
}

Widget _buildMaterialDialogPage(BuildContext context) {
  final definition = controlCatalog.firstWhere(
    (item) => item.id == 'app-material-dialog',
  );
  return ControlTestPage(definition: definition);
}

class _DynamicIslandAnimationPage extends StatefulWidget {
  const _DynamicIslandAnimationPage();

  @override
  State<_DynamicIslandAnimationPage> createState() =>
      _DynamicIslandAnimationPageState();
}

class _DynamicIslandAnimationPageState
    extends State<_DynamicIslandAnimationPage> {
  final AppDynamicIslandMessageController _controller =
      AppDynamicIslandMessageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _show() {
    _controller.show(
      const AppDynamicIslandMessageData(
        appName: 'Luma UI Lab',
        title: '灵动岛消息',
        message: '120×27 连续变形成 330×82，正文按最终尺寸排版。',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const AppPageHeader(
            title: '灵动岛消息动画',
            subtitle: '紧凑态与消息态共用可重定向 spring，正文按最终尺寸排版',
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppDynamicIslandMessage(
                      controller: _controller,
                      onTap: _controller.dismiss,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: const ValueKey(
                        'animation-dynamic-island-page-trigger',
                      ),
                      onPressed: _show,
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('播放灵动岛消息'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildMotionScenesPage(BuildContext context) {
  return const _MotionScenesPage();
}

class _MotionScenesPage extends StatelessWidget {
  const _MotionScenesPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const AppPageHeader(
            title: '统一 Motion 场景目录',
            subtitle: '八类场景共享规格、控制器与进度模型；减少动态效果时直接收敛',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
              children: [
                for (final definition in AppMotionScenes.definitions) ...[
                  AppMotionSceneDemo(scene: definition.scene),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildSidebarMotionPage(BuildContext context) {
  return const _SidebarMotionPage();
}

class _SidebarMotionPage extends StatefulWidget {
  const _SidebarMotionPage();

  @override
  State<_SidebarMotionPage> createState() => _SidebarMotionPageState();
}

class _SidebarMotionPageState extends State<_SidebarMotionPage> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AppPageHeader(
            title: '侧边栏展开 / 收起',
            subtitle: '沿用 192ms 打开 / 160ms 关闭；标题保持稳定',
            actions: [
              IconButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                tooltip: _expanded ? '收起侧边栏' : '展开侧边栏',
                icon: Icon(
                  _expanded ? Icons.menu_open_rounded : Icons.menu_rounded,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: AppSidebarLayout(
              expanded: _expanded,
              header: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '侧边栏动画',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              sidebar: ListView(
                padding: const EdgeInsets.all(12),
                children: const [
                  ListTile(
                    leading: Icon(Icons.folder_outlined),
                    title: Text('项目一'),
                  ),
                  ListTile(
                    leading: Icon(Icons.folder_outlined),
                    title: Text('项目二'),
                  ),
                  ListTile(
                    leading: Icon(Icons.history_rounded),
                    title: Text('最近使用'),
                  ),
                ],
              ),
              child: const Padding(
                padding: EdgeInsets.all(24),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text('正文会随侧边栏按 1.0W 位移。'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

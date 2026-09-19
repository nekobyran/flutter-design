import 'package:flutter/material.dart';

import '../../motion/app_motion_scene.dart';

import '../../shared/widgets/app_content_page_switcher.dart';
import '../../shared/widgets/app_dynamic_island_message.dart';
import '../../shared/widgets/app_material_dialog.dart';
import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_seamless_card.dart';
import '../../shared/widgets/app_sidebar_layout.dart';
import '../../shared/widgets/app_toast.dart';

class AnimationPage extends StatefulWidget {
  const AnimationPage({super.key});

  @override
  State<AnimationPage> createState() => _AnimationPageState();
}

class _AnimationPageState extends State<AnimationPage> {
  final AppToastController _toastController = AppToastController();
  final AppDynamicIslandMessageController _dynamicIslandController =
      AppDynamicIslandMessageController();
  bool _alternateContent = false;
  bool _sidebarExpanded = false;

  @override
  void dispose() {
    _dynamicIslandController.dispose();
    _toastController.dispose();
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

  void _showBottomToast() {
    _toastController.show(
      title: '底部 Toast',
      placement: AppToastPlacement.bottom,
      message:
          '从底部渐显上移，并先放大再收回。多个通知自动向上堆叠；视口保留三层高度，可滚动查看其余。右滑可清除，点击可展开详情并暂停倒计时。',
    );
  }

  void _showTopRightToast() {
    _toastController.show(
      title: '右上角 Toast',
      placement: AppToastPlacement.topRight,
      message: '卡片先以更大面积进入再缩回，文字从约 10° 旋转复位并渐显；底部进度表示剩余显示时间。',
    );
  }

  void _showTopToast() {
    _toastController.show(
      title: '上方 Toast',
      placement: AppToastPlacement.top,
      message: '通知从中心向左右展开，关闭时反向收拢。这个示例的点击行为可替换成任意业务回调。',
      onTap: (context) async {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('上方 Toast 执行了自定义点击回调')));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppToastHost(
      controller: _toastController,
      child: Column(
        children: [
          const AppPageHeader(
            title: '动画',
            subtitle: '页面、容器、弹窗、灵动岛、侧边栏与通知动效；全部支持减少动态效果',
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey('animation-showcase'),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
              children: [
                _MotionSection(
                  title: '灵动岛消息动画',
                  description:
                      '常驻紧凑态为 120×27；触发消息后以可重定向 spring 连续变形成 330×82，并保持正文按最终尺寸排版。应用外浮窗使用同一几何与动效契约。',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: AppDynamicIslandMessage(
                          controller: _dynamicIslandController,
                          onTap: _dynamicIslandController.dismiss,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton.icon(
                            key: const ValueKey(
                              'animation-dynamic-island-trigger',
                            ),
                            onPressed: _showDynamicIslandPreview,
                            icon: const Icon(
                              Icons.notifications_active_rounded,
                            ),
                            label: const Text('播放灵动岛消息'),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey(
                              'animation-dynamic-island-dismiss',
                            ),
                            onPressed: _dynamicIslandController.dismiss,
                            icon: const Icon(Icons.close_rounded),
                            label: const Text('收回紧凑态'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _MotionSection(
                  title: '无缝容器变换',
                  description:
                      '源卡片沿真实屏幕矩形连续变成目标 Surface；目标既可以是模态详情，也可以是页面中的另一张卡片，关闭严格反向回到来源。',
                  child: AppSeamlessCard(
                    semanticLabel: '打开无缝卡片动画',
                    child: const _SeamlessPreviewCard(),
                    expandedBuilder: (context, dismiss) =>
                        _SeamlessExpandedCard(onClose: dismiss),
                  ),
                ),
                _MotionSection(
                  title: '独立页面动画',
                  description:
                      '真实 Back/Pop 页面使用应用级 shared-axis + fade-through；同页面内容切换不使用页面位移。',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const ValueKey('animation-open-independent-page'),
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => const _AnimationDetailPage(),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('进入独立页面'),
                    ),
                  ),
                ),
                _MotionSection(
                  title: '同路由内容切换',
                  description: '外层页面与导航保持稳定，只对替换内容做 220ms fade。',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => setState(
                          () => _alternateContent = !_alternateContent,
                        ),
                        icon: const Icon(Icons.swap_horiz_rounded),
                        label: const Text('切换内容'),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 72,
                        child: AppContentPageSwitcher(
                          child: Align(
                            key: ValueKey(_alternateContent),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _alternateContent ? '第二组内容' : '第一组内容',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _MotionSection(
                  title: '自有 Material 弹窗动画',
                  description:
                      '官方 Material 3 弹窗进入使用 0.80→1.00 中心放大 + 淡入 400ms；退出保持最终尺寸，仅淡出 150ms。',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        key: const ValueKey(
                          'animation-material-dialog-trigger',
                        ),
                        onPressed: () async {
                          final result = await showAppMaterialNameDialog(
                            context,
                          );
                          if (!context.mounted || result == null) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(content: Text('已创建“$result”')),
                            );
                        },
                        icon: const Icon(Icons.create_new_folder_outlined),
                        label: const Text('新建项目'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey(
                          'animation-material-dialog-confirm-trigger',
                        ),
                        onPressed: () => showAppMaterialDialog<void>(
                          context,
                          builder: (context) => AlertDialog(
                            icon: const Icon(Icons.delete_outline_rounded),
                            title: const Text('删除所选项目？'),
                            content: const Text('此操作只用于展示确认弹窗的 Material 语义。'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('取消'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('确认删除'),
                              ),
                            ],
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('确认弹窗'),
                      ),
                    ],
                  ),
                ),

                _MotionSection(
                  title: '统一 Motion 场景目录',
                  description:
                      '八类场景共享 MotionSpec / AppMotionController / MorphProgress；空间层与 effects 层分离，可中断 retarget，减少动态效果时直接 settle。',
                  child: Column(
                    children: [
                      for (final definition in AppMotionScenes.definitions) ...[
                        AppMotionSceneDemo(scene: definition.scene),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
                _MotionSection(
                  title: '侧边栏展开 / 收起',

                  description:
                      '沿用旧版 192ms 打开 / 160ms 关闭；侧边栏移动 0.5W，正文移动 1.0W，顶部标题保持稳定。',
                  child: SizedBox(
                    height: 300,
                    child: AppSidebarLayout(
                      expanded: _sidebarExpanded,
                      header: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            const SizedBox(width: 48),
                            Text(
                              '侧边栏动画',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => setState(
                                () => _sidebarExpanded = !_sidebarExpanded,
                              ),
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
                        padding: EdgeInsets.all(20),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text('正文会随侧边栏按 1.0W 位移。'),
                        ),
                      ),
                    ),
                  ),
                ),
                _MotionSection(
                  title: 'Toast 动画',
                  description: '底部、右上与上方三类通知使用不同进入/退出空间语义；进度条表示生命周期。',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.tonalIcon(
                        key: const ValueKey('show-bottom-toast'),
                        onPressed: _showBottomToast,
                        icon: const Icon(Icons.vertical_align_bottom_rounded),
                        label: const Text('底部 Toast'),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey('show-top-right-toast'),
                        onPressed: _showTopRightToast,
                        icon: const Icon(Icons.north_east_rounded),
                        label: const Text('右上角 Toast'),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey('show-top-toast'),
                        onPressed: _showTopToast,
                        icon: const Icon(Icons.vertical_align_top_rounded),
                        label: const Text('上方 Toast'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MotionSection extends StatelessWidget {
  const _MotionSection({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SeamlessPreviewCard extends StatelessWidget {
  const _SeamlessPreviewCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('seamless-card-preview'),
      width: 360,
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_motion_rounded,
            size: 36,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('点击展开', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                const Text('当前示例变成模态详情；同一控件也可直接变成页面中的另一张卡片'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SeamlessExpandedCard extends StatelessWidget {
  const _SeamlessExpandedCard({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_motion_rounded, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '无缝卡片详情',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                tooltip: '关闭',
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            '展开过程插值真实源卡片矩形、目标矩形与圆角。源内容保持原始排版尺寸，目标内容从一开始就按最终 Surface 尺寸布局，只通过渐显与轻微位移完成交接，避免文字跟随容器拉伸或突然重排。',
          ),
          const SizedBox(height: 16),
          const Text(
            '当前示例使用模态背景；切换为 card presentation 后可无 scrim 地变成另一张卡片。Toast 详情仍使用模态形态并在打开期间暂停通知寿命。',
          ),
        ],
      ),
    );
  }
}

class _AnimationDetailPage extends StatelessWidget {
  const _AnimationDetailPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: '独立页面动画',
              subtitle: '这个页面拥有自己的 Back/Pop 层级',
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            const Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Push 与 Pop 使用全局独立页面转场；返回并非机械倒放。'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

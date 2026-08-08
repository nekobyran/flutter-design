import 'package:flutter/material.dart';

import '../../shared/widgets/showcase_section.dart';
import '../../theme/app_page_transitions.dart';
import 'showcase_list.dart';

class MotionShowcase extends StatefulWidget {
  const MotionShowcase({super.key});

  @override
  State<MotionShowcase> createState() => _MotionShowcaseState();
}

class _MotionShowcaseState extends State<MotionShowcase>
    with SingleTickerProviderStateMixin {
  late final AnimationController _listController;
  bool _alternateState = false;

  @override
  void initState() {
    super.initState();
    _listController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..forward();
  }

  @override
  void dispose() {
    _listController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ShowcaseList(
      children: [
        ShowcaseSection(
          title: '独立页面 Google Play 转场',
          description:
              '按你提供的 Google Play 录屏逐帧校准：独立页是纯 fade-through、无水平位移。push 约 176ms，由 delegatedTransition 真实驱动旧页淡出，新页在后段持续渐显；pop 约 128ms，详情淡出时下层原页提前恢复，避免肉眼硬切。',
          child: DemoSurface(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  key: const ValueKey('open-independent-page'),
                  onPressed: () => Navigator.of(context).push(
                    AppIndependentPageRoute<void>(
                      settings: const RouteSettings(name: '/motion-detail'),
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          const _MotionDetailPage(),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('进入独立页面'),
                ),
                const Text('前景与背景各自由 route animation 驱动，不把新页嵌进旧页动画。'),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '同路由内容替换',
          description: '220ms，仅内容渐隐—替换—渐显；标题、导航和窗口框架不动。',
          child: DemoSurface(
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: ListTile(
                    key: ValueKey(_alternateState),
                    leading: Icon(
                      _alternateState
                          ? Icons.dark_mode_outlined
                          : Icons.light_mode_outlined,
                    ),
                    title: Text(_alternateState ? '暗色状态内容' : '亮色状态内容'),
                    subtitle: const Text('几何位置保持不变'),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      setState(() => _alternateState = !_alternateState),
                  child: const Text('替换内容'),
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '列表淡入上移',
          description:
              '参考 MaterialFiles 的 alpha + 25% Y 位移组合，并按技能规范限制为 4 项、800ms、150ms 交错。',
          child: DemoSurface(
            child: Column(
              children: [
                for (var index = 0; index < 4; index++)
                  _StaggeredListItem(
                    index: index,
                    controller: _listController,
                    reduceMotion: reduceMotion,
                  ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: reduceMotion
                      ? null
                      : () => _listController.forward(from: 0),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('重播样板'),
                ),
              ],
            ),
          ),
        ),
        ShowcaseSection(
          title: '媒体淡入缩放',
          description: '单个重点媒体使用 opacity 0→1、scale .95→1；不与 40dp 上移动效叠加。',
          child: _ScaleMediaDemo(reduceMotion: reduceMotion),
        ),
        ShowcaseSection(
          title: '局部状态与减少动态',
          child: DemoSurface(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('hover / focus / pressed：80–200ms'),
                  subtitle: const Text('入场 ease-out，退场 ease-in；不循环、不弹跳。'),
                  trailing: Switch(
                    value: _alternateState,
                    onChanged: (value) =>
                        setState(() => _alternateState = value),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(
                    reduceMotion
                        ? Icons.motion_photos_off_rounded
                        : Icons.animation_rounded,
                  ),
                  title: Text(reduceMotion ? '系统已要求减少动态' : '系统允许完整动效'),
                  subtitle: const Text('减少动态时取消位移、缩放与延迟，但保留颜色、焦点和语义反馈。'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StaggeredListItem extends StatelessWidget {
  const _StaggeredListItem({
    required this.index,
    required this.controller,
    required this.reduceMotion,
  });

  final int index;
  final AnimationController controller;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final start = index * .12;
    final end = (.64 + index * .12).clamp(0.0, 1.0);
    final animation = reduceMotion
        ? const AlwaysStoppedAnimation<double>(1)
        : CurvedAnimation(
            parent: controller,
            curve: Interval(start, end, curve: Curves.easeOutCubic),
          );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .25),
          end: Offset.zero,
        ).animate(animation),
        child: ListTile(
          leading: CircleAvatar(child: Text('${index + 1}')),
          title: Text('渐进展示项 ${index + 1}'),
          subtitle: const Text('滚动或完成后不重复播放'),
        ),
      ),
    );
  }
}

class _ScaleMediaDemo extends StatefulWidget {
  const _ScaleMediaDemo({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_ScaleMediaDemo> createState() => _ScaleMediaDemoState();
}

class _ScaleMediaDemoState extends State<_ScaleMediaDemo> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<double>(
          key: ValueKey(_generation),
          duration: widget.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 800),
          curve: Curves.easeOut,
          tween: Tween(begin: .0, end: 1),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.scale(scale: .95 + .05 * value, child: child),
          ),
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primaryContainer,
                  Theme.of(context).colorScheme.tertiaryContainer,
                ],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.auto_awesome_mosaic_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: widget.reduceMotion
              ? null
              : () => setState(() => _generation++),
          icon: const Icon(Icons.replay_rounded),
          label: const Text('重播媒体动效'),
        ),
      ],
    );
  }
}

class _MotionDetailPage extends StatelessWidget {
  const _MotionDetailPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('independent-motion-detail-page'),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          tooltip: '返回',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('独立页面'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.layers_rounded,
                    size: 88,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Google Play 式渐隐转场',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '旧页面先短移并快速淡出，新页面随后从右侧短移淡入；点击返回可查看相同层级节奏的反向动画。',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('返回展示页'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../motion/app_motion_effects.dart';
import '../../shared/widgets/app_page_header.dart';

/// Interactive consumer of the same public effect wrapper used by applications.
class ReadyMotionDemo extends StatefulWidget {
  const ReadyMotionDemo({super.key});

  @override
  State<ReadyMotionDemo> createState() => _ReadyMotionDemoState();
}

class _ReadyMotionDemoState extends State<ReadyMotionDemo> {
  AppMotionDamping _damping = AppMotionDamping.critical;
  bool _alternate = false;
  final Set<String> _effects = {'move', 'radius', 'scale', 'rotation', 'fade'};

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = _alternate;
    final target = AppMotionValues(
      offset: active && _effects.contains('move')
          ? const Offset(48, -24)
          : Offset.zero,
      borderRadius: active && _effects.contains('radius') ? 40 : 12,
      scale: active && _effects.contains('scale') ? .78 : 1,
      rotation: active && _effects.contains('rotation') ? .32 : 0,
      opacity: active && _effects.contains('fade') ? .2 : 1,
    );
    return Scaffold(
      body: Column(
        children: [
          const AppPageHeader(
            title: '组合动效 · AppMotionEffects',
            subtitle: '连续点按会保留当前位置与速度；同一组件始终保持挂载',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (mode, label) in [
                      (AppMotionDamping.underdamped, '欠阻尼 / Underdamped'),
                      (AppMotionDamping.critical, '临界阻尼 / Critical'),
                      (AppMotionDamping.overdamped, '过阻尼 / Overdamped'),
                    ])
                      ChoiceChip(
                        key: ValueKey('motion-damping-${mode.name}'),
                        label: Text(label),
                        selected: _damping == mode,
                        onSelected: (_) => setState(() => _damping = mode),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (id, label) in [
                      ('move', '位移 / Move'),
                      ('radius', '圆角 / Radius'),
                      ('scale', '缩放 / Scale'),
                      ('rotation', '旋转 / Rotate'),
                      ('fade', '渐隐 / Fade'),
                    ])
                      FilterChip(
                        label: Text(label),
                        selected: _effects.contains(id),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _effects.add(id);
                          } else {
                            _effects.remove(id);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 280,
                  child: Center(
                    child: AppMotionEffects(
                      key: const ValueKey('ready-motion-effect'),
                      target: target,
                      damping: _damping,
                      child: ColoredBox(
                        color: scheme.primaryContainer,
                        child: SizedBox(
                          width: 160,
                          height: 160,
                          child: Center(
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 48,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Center(
                  child: FilledButton.icon(
                    key: const ValueKey('ready-motion-redirect'),
                    onPressed: () => setState(() => _alternate = !_alternate),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('连续重定向 / Redirect'),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '可把按钮、卡片、图标或整段内容放入同一个公共动效组件。'
                  '布局尺寸保持稳定，绘制与命中区域跟随变换。'
                  '无缝卡片展开仍使用 AppSeamlessCard 的几何交接。',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

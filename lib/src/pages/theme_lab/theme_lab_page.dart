import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/showcase_section.dart';

class ThemeLabPage extends StatelessWidget {
  const ThemeLabPage({
    super.key,
    required this.seedColor,
    required this.onSeedColorChanged,
  });
  final Color seedColor;
  final ValueChanged<Color> onSeedColorChanged;

  static const colors = [
    Color(0xFF6750A4),
    Color(0xFF006A60),
    Color(0xFF8C4A60),
    Color(0xFF385CA8),
    Color(0xFF785900),
    Color(0xFF00658A),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        const AppPageHeader(
          title: '主题实验室',
          subtitle: '用种子色生成完整、可访问的 Material 3 色彩角色',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 48),
            children: [
              ShowcaseSection(
                title: '种子色',
                description: '选择颜色后，所有 surface、container 与 on-* 角色同步更新。',
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final color in colors)
                      Semantics(
                        button: true,
                        selected: color == seedColor,
                        label: '选择种子色 ${color.toARGB32().toRadixString(16)}',
                        child: InkWell(
                          onTap: () => onSeedColorChanged(color),
                          borderRadius: BorderRadius.circular(18),
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 160),
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: color == seedColor
                                    ? scheme.onSurface
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: color == seedColor
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ShowcaseSection(
                title: '色彩角色',
                child: ResponsiveWrap(
                  minItemWidth: 210,
                  children: [
                    _ColorRole('Primary', scheme.primary, scheme.onPrimary),
                    _ColorRole(
                      'Primary container',
                      scheme.primaryContainer,
                      scheme.onPrimaryContainer,
                    ),
                    _ColorRole(
                      'Secondary',
                      scheme.secondary,
                      scheme.onSecondary,
                    ),
                    _ColorRole('Tertiary', scheme.tertiary, scheme.onTertiary),
                    _ColorRole(
                      'Surface container',
                      scheme.surfaceContainer,
                      scheme.onSurface,
                    ),
                    _ColorRole('Error', scheme.error, scheme.onError),
                  ],
                ),
              ),
              ShowcaseSection(
                title: '排版比例',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Display small',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Headline medium',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Title large',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Body large · 清晰的正文层级与舒适行高',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ColorRole extends StatelessWidget {
  const _ColorRole(this.label, this.background, this.foreground);
  final String label;
  final Color background;
  final Color foreground;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 116,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.bottomLeft,
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

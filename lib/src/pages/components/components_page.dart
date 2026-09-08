import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/showcase_section.dart';
import 'interaction_showcase.dart';
import 'layout_showcase.dart';
import 'motion_showcase.dart';
import 'navigation_showcase.dart';
import 'platform_showcase.dart';
import 'selection_showcase.dart';
import 'showcase_list.dart';
import 'specification_showcase.dart';

class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => ComponentsPageState();
}

class ComponentsPageState extends State<ComponentsPage> {
  bool handleEscape() => false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppPageHeader(
          title: '规范展示',
          subtitle: '所有控件集中在同一页面纵向浏览；每个样板都直接标注适用、禁止与交互标准',
        ),
        Expanded(
          child: ShowcaseStandardScope(
            enabled: true,
            child: ShowcaseScrollScope(
              embedded: true,
              child: SingleChildScrollView(
                key: const PageStorageKey('all-component-showcases'),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 64),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ShowcaseGroupHeader(
                      icon: Icons.widgets_outlined,
                      title: '基础控件',
                      description: '按钮、输入、选择、自绘控件、独立动作卡片与页面级主操作。',
                    ),
                    InteractionShowcase(mode: InteractionShowcaseMode.controls),
                    _ShowcaseGroupHeader(
                      icon: Icons.menu_open_rounded,
                      title: '菜单与弹窗',
                      description: '动作菜单、子菜单、确认弹窗与触发点定位。',
                    ),
                    InteractionShowcase(mode: InteractionShowcaseMode.menus),
                    _ShowcaseGroupHeader(
                      icon: Icons.checklist_rounded,
                      title: '多选与批量操作',
                      description: '选择列表、批量动作栏以及桌面/移动的自适应呈现。',
                    ),
                    SelectionShowcase(),
                    _ShowcaseGroupHeader(
                      icon: Icons.navigation_outlined,
                      title: '导航',
                      description: '主导航、侧边栏、分类、筛选、页面标签与深层选择。',
                    ),
                    NavigationShowcase(),
                    _ShowcaseGroupHeader(
                      icon: Icons.dashboard_customize_outlined,
                      title: '布局',
                      description: '主从布局、滚动条、分隔拖动和 surface 层级。',
                    ),
                    LayoutShowcase(),
                    _ShowcaseGroupHeader(
                      icon: Icons.animation_rounded,
                      title: '动效',
                      description: '页面转场、同路由替换、列表/媒体进入和减少动态。',
                    ),
                    MotionShowcase(),
                    _ShowcaseGroupHeader(
                      icon: Icons.devices_rounded,
                      title: '平台',
                      description: 'Windows、Android、运行环境与 Flutter/Rust 分层。',
                    ),
                    PlatformShowcase(),
                    _ShowcaseGroupHeader(
                      icon: Icons.rule_folder_outlined,
                      title: '规范索引',
                      description: '页面末尾集中列出当前 Flutter Design 规范与对应样板位置。',
                    ),
                    SpecificationShowcase(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ShowcaseGroupHeader extends StatelessWidget {
  const _ShowcaseGroupHeader({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 24),
      child: Semantics(
        header: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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

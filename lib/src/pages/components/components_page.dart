import 'package:flutter/material.dart';

import '../../shared/widgets/app_category_bar.dart';
import '../../shared/widgets/app_page_header.dart';
import 'interaction_showcase.dart';
import 'layout_showcase.dart';
import 'motion_showcase.dart';
import 'navigation_showcase.dart';
import 'platform_showcase.dart';
import 'selection_showcase.dart';
import 'specification_showcase.dart';

class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});

  @override
  State<ComponentsPage> createState() => ComponentsPageState();
}

class ComponentsPageState extends State<ComponentsPage> {
  static const _categories = ['控件', '菜单', '多选', '导航', '布局', '动效', '平台', '规范索引'];

  int _category = 0;

  bool handleEscape() {
    if (_category == 0) return false;
    setState(() => _category = 0);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppPageHeader(
          title: '规范展示',
          subtitle: 'Flutter/Material 3 控件、布局、动效与平台交互的可操作样板',
          actions: [
            IconButton(
              onPressed: () => setState(() => _category = 7),
              tooltip: '打开规范索引',
              icon: const Icon(Icons.rule_folder_outlined),
            ),
          ],
        ),
        AppCategoryBar(
          key: const ValueKey('component-category-bar'),
          labels: _categories,
          selectedIndex: _category,
          onSelected: (value) => setState(() => _category = value),
        ),
        Expanded(
          child: IndexedStack(
            index: _category,
            children: const [
              InteractionShowcase(mode: InteractionShowcaseMode.controls),
              InteractionShowcase(mode: InteractionShowcaseMode.menus),
              SelectionShowcase(),
              NavigationShowcase(),
              LayoutShowcase(),
              MotionShowcase(),
              PlatformShowcase(),
              SpecificationShowcase(),
            ],
          ),
        ),
      ],
    );
  }
}

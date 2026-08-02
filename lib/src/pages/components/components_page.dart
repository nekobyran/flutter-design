import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/showcase_section.dart';

class ComponentsPage extends StatefulWidget {
  const ComponentsPage({super.key});
  @override
  State<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends State<ComponentsPage> {
  int _category = 0;
  bool _switchValue = true;
  double _sliderValue = .62;
  String _choice = '标准';
  static const _categories = ['操作', '选择', '反馈', '输入'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppPageHeader(
          title: '组件陈列',
          subtitle: 'Material 3 原语、状态与组合方式',
          actions: [
            IconButton(
              onPressed: () {},
              tooltip: '复制页面',
              icon: const Icon(Icons.copy_all_outlined),
            ),
          ],
        ),
        _CategoryBar(
          labels: _categories,
          selectedIndex: _category,
          onSelected: (value) => setState(() => _category = value),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
            children: [
              if (_category == 0) ...[
                ShowcaseSection(
                  title: '按钮',
                  description: '根据动作强调级别选择 Filled、Tonal、Outlined 或 Text。',
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(onPressed: () {}, child: const Text('主要操作')),
                      FilledButton.tonal(
                        onPressed: () {},
                        child: const Text('次要操作'),
                      ),
                      OutlinedButton(
                        onPressed: () {},
                        child: const Text('普通操作'),
                      ),
                      TextButton(onPressed: () {}, child: const Text('轻量操作')),
                      IconButton.filledTonal(
                        onPressed: () {},
                        tooltip: '收藏',
                        icon: const Icon(Icons.favorite_border_rounded),
                      ),
                    ],
                  ),
                ),
                ShowcaseSection(
                  title: '动作卡片',
                  child: ResponsiveWrap(
                    children: [
                      _ActionCard(
                        icon: Icons.rocket_launch_outlined,
                        title: '创建原型',
                        body: '从自适应页面骨架快速开始。',
                        action: '新建',
                      ),
                      _ActionCard(
                        icon: Icons.library_books_outlined,
                        title: '浏览规范',
                        body: '查看颜色、布局与交互原则。',
                        action: '打开',
                      ),
                    ],
                  ),
                ),
              ] else if (_category == 1) ...[
                ShowcaseSection(
                  title: '开关与范围',
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('启用即时预览'),
                        subtitle: const Text('修改主题后立即刷新组件'),
                        value: _switchValue,
                        onChanged: (value) =>
                            setState(() => _switchValue = value),
                      ),
                      const Divider(),
                      ListTile(
                        title: const Text('界面密度'),
                        subtitle: Slider(
                          value: _sliderValue,
                          label: '${(_sliderValue * 100).round()}%',
                          onChanged: (value) =>
                              setState(() => _sliderValue = value),
                        ),
                        trailing: Text('${(_sliderValue * 100).round()}%'),
                      ),
                    ],
                  ),
                ),
                ShowcaseSection(
                  title: '单选标签',
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final label in ['紧凑', '标准', '舒展'])
                        ChoiceChip(
                          label: Text(label),
                          selected: _choice == label,
                          onSelected: (_) => setState(() => _choice = label),
                        ),
                    ],
                  ),
                ),
              ] else if (_category == 2) ...[
                const ShowcaseSection(
                  title: '进度与提示',
                  child: _FeedbackExamples(),
                ),
              ] else ...[
                ShowcaseSection(
                  title: '文本输入',
                  child: ResponsiveWrap(
                    children: [
                      const TextField(
                        decoration: InputDecoration(
                          labelText: '项目名称',
                          prefixIcon: Icon(Icons.drive_file_rename_outline),
                        ),
                      ),
                      const TextField(
                        decoration: InputDecoration(
                          labelText: '搜索组件',
                          prefixIcon: Icon(Icons.search_rounded),
                          suffixIcon: Icon(Icons.tune_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (context, index) => TextButton(
          onPressed: () => onSelected(index),
          style: TextButton.styleFrom(
            foregroundColor: selectedIndex == index
                ? scheme.primary
                : scheme.onSurfaceVariant,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(labels[index]),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 3,
                width: selectedIndex == index ? 28 : 0,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
  });
  final IconData icon;
  final String title;
  final String body;
  final String action;
  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 18),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () {}, child: Text(action)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedbackExamples extends StatelessWidget {
  const _FeedbackExamples();
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(value: .72),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('设计令牌已同步'))),
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('显示 Snackbar'),
            ),
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('确认操作'),
                  content: const Text('这是一个自适应确认弹窗范例。'),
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
              label: const Text('打开 Dialog'),
            ),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import 'control_catalog.dart';
import 'control_test_page.dart';
import 'showcase_catalog.dart';

class ControlCatalogPage extends StatelessWidget {
  const ControlCatalogPage({super.key});

  /// Card width band for the catalog grid.
  ///
  /// The shell sidebar is 224 wide expanded and 60 wide icon-only, so one
  /// window size produces two very different usable widths. A MediaQuery
  /// orientation split ignored that and jumped between 4 and 2 columns.
  ///
  /// The band is 260..320 because that is the measured card width the catalog
  /// already looked right at: a 1049-wide window lands on 2 columns of 446 px
  /// *before* the sidebar is subtracted, and the reference frames that read
  /// best sat near 277 px per card. Below 260 the description column wraps to
  /// unreadable stubs; above 320 the card turns into a long empty strip.
  static const double minCardWidth = ShowcaseCatalogGrid.minCardWidth;
  static const double maxCardWidth = ShowcaseCatalogGrid.maxCardWidth;
  static const int maxColumns = ShowcaseCatalogGrid.maxColumns;
  static const double cardExtent = ShowcaseCatalogGrid.cardExtent;

  @override
  Widget build(BuildContext context) {
    final definitions = [
      ...controlCatalogForArea(ControlShowcaseArea.controls),
      ...controlCatalog.where(
        (item) => item.owned && item.area != ControlShowcaseArea.controls,
      ),
    ];
    return Column(
      children: [
        const AppPageHeader(
          title: '控件',
          subtitle: '全部自有组件都可从这里进入；页面与动画目录保留对应分类，“自有”标签标识公共组件。',
        ),
        Expanded(
          child: ShowcaseCatalogGrid(
            gridKey: const ValueKey('control-catalog-grid'),
            itemCount: definitions.length,
            itemBuilder: (context, index) {
              final definition = definitions[index];
              return ShowcaseCatalogCard(
                cardKey: ValueKey('control-card-${definition.id}'),
                icon: definition.icon,
                title: definition.title,
                englishName: definition.englishName,
                subtitle: definition.subtitle,
                owned: definition.owned,
                enabled: definition.enabled,
                badge: definition.enabled ? null : '已禁用',
                actionLabel: definition.enabled
                    ? '进入测试'
                    : '改用 ${definition.replacedBy ?? '新组件'}',
                onTap: definition.enabled
                    ? () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              ControlTestPage(definition: definition),
                        ),
                      )
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }
}

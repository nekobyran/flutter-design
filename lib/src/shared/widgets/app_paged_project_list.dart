import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../platform/app_platform_profile.dart';
import 'app_responsive_grid.dart';

/// A non-infinite, paged list of project items.
///
/// Features:
/// - Fixed items per page, customizable via [pageSize].
/// - Responsive adaptive column calculation for project cards based on available width.
/// - Bottom bar displaying current page / total pages.
/// - First page, Previous page, Next page, and Last page navigation buttons.
/// - Complete boundary handling, empty list support, and controlled [currentPage]
///   with [onPageChanged] callback.
/// - Every navigation action uses Material [IconButton] with tooltips and a
///   minimum 48dp hit test area.
class AppPagedProjectList<T> extends StatefulWidget {
  const AppPagedProjectList({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.pageSize = 6,
    this.currentPage,
    this.initialPage = 1,
    this.onPageChanged,
    this.emptyPlaceholder,
    this.minItemWidth = 240.0,
    this.maxItemWidth = 360.0,
    this.spacing = 12.0,
    this.itemExtent,
    this.childAspectRatio = 1.2,
    this.padding = const EdgeInsets.all(16.0),
    this.platform,
    this.pageLabelBuilder,
    this.tooltipFirstPage = '第一页',
    this.tooltipPrevPage = '上一页',
    this.tooltipNextPage = '下一页',
    this.tooltipLastPage = '最后一页',
    this.shrinkWrap = false,
  }) : assert(pageSize > 0, 'pageSize must be greater than 0'),
       assert(minItemWidth > 0, 'minItemWidth must be positive'),
       assert(
         maxItemWidth >= minItemWidth,
         'maxItemWidth must not be below minItemWidth',
       ),
       assert(initialPage >= 1, 'initialPage must be at least 1');

  /// All items across all pages.
  final List<T> items;

  /// Builder for rendering each item on the active page.
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Fixed number of items displayed per page.
  final int pageSize;

  /// Controlled current page (1-based).
  /// When non-null, this widget behaves as a controlled component.
  final int? currentPage;

  /// The initial page when uncontrolled (1-based).
  final int initialPage;

  /// Callback invoked when the user navigates to a new page.
  final ValueChanged<int>? onPageChanged;

  /// Optional widget displayed when [items] is empty.
  final Widget? emptyPlaceholder;

  /// Minimum width of a project card before dropping a column.
  final double minItemWidth;

  /// Maximum width of a project card before adding a column.
  final double maxItemWidth;

  /// Spacing between rows and columns.
  final double spacing;

  /// Optional fixed height for each item card.
  final double? itemExtent;

  /// Aspect ratio for item cards if [itemExtent] is null.
  final double childAspectRatio;

  /// Padding around the item grid.
  final EdgeInsetsGeometry padding;

  /// Target platform override for desktop/mobile testing.
  final TargetPlatform? platform;

  /// Custom formatter for the current / total pages label.
  final String Function(int currentPage, int totalPages)? pageLabelBuilder;

  /// Tooltip for the first page button.
  final String tooltipFirstPage;

  /// Tooltip for the previous page button.
  final String tooltipPrevPage;

  /// Tooltip for the next page button.
  final String tooltipNextPage;

  /// Tooltip for the last page button.
  final String tooltipLastPage;

  /// Whether the grid should shrink-wrap its contents.
  final bool shrinkWrap;

  @override
  State<AppPagedProjectList<T>> createState() => _AppPagedProjectListState<T>();
}

class _AppPagedProjectListState<T> extends State<AppPagedProjectList<T>> {
  late int _internalPage;

  @override
  void initState() {
    super.initState();
    _internalPage = widget.initialPage;
  }

  @override
  void didUpdateWidget(covariant AppPagedProjectList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentPage != null) {
      _internalPage = widget.currentPage!;
      return;
    }

    final totalPages = _calculateTotalPages();
    if (totalPages > 0 && _internalPage > totalPages) {
      _internalPage = totalPages;
    }
  }

  int _calculateTotalPages() {
    if (widget.items.isEmpty) return 0;
    return (widget.items.length / widget.pageSize).ceil();
  }

  int _resolveEffectivePage(int totalPages) {
    if (totalPages == 0) return 0;
    final target = widget.currentPage ?? _internalPage;
    return target.clamp(1, totalPages);
  }

  void _navigateToPage(int targetPage, int totalPages) {
    if (totalPages == 0) return;
    final clamped = targetPage.clamp(1, totalPages);
    final current = _resolveEffectivePage(totalPages);
    if (clamped == current) return;

    if (widget.currentPage == null) {
      setState(() {
        _internalPage = clamped;
      });
    }
    widget.onPageChanged?.call(clamped);
  }

  bool _isDesktop(BuildContext context) {
    final targetPlatform = widget.platform ?? Theme.of(context).platform;
    return AppPlatformProfile.usesDesktopLayout(platform: targetPlatform);
  }

  Widget _buildNavButton({
    required Key key,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
    required bool isDesktop,
  }) {
    return IconButton(
      key: key,
      tooltip: tooltip,
      icon: Icon(icon),
      onPressed: onPressed,
      visualDensity: isDesktop ? VisualDensity.compact : null,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: const EdgeInsets.all(12),
    );
  }

  Widget _buildPaginationBar({
    required BuildContext context,
    required int effectivePage,
    required int totalPages,
    required bool isDesktop,
  }) {
    final theme = Theme.of(context);
    final hasPages = totalPages > 0;
    final canGoPrev = hasPages && effectivePage > 1;
    final canGoNext = hasPages && effectivePage < totalPages;

    final pageLabel =
        widget.pageLabelBuilder?.call(effectivePage, totalPages) ??
        '第 $effectivePage 页 / 共 $totalPages 页';

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildNavButton(
              key: const ValueKey('paged-project-list-first-page'),
              tooltip: widget.tooltipFirstPage,
              icon: Icons.first_page_rounded,
              onPressed: canGoPrev
                  ? () => _navigateToPage(1, totalPages)
                  : null,
              isDesktop: isDesktop,
            ),
            const SizedBox(width: 4),
            _buildNavButton(
              key: const ValueKey('paged-project-list-prev-page'),
              tooltip: widget.tooltipPrevPage,
              icon: Icons.chevron_left_rounded,
              onPressed: canGoPrev
                  ? () => _navigateToPage(effectivePage - 1, totalPages)
                  : null,
              isDesktop: isDesktop,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                pageLabel,
                key: const ValueKey('paged-project-list-page-label'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            _buildNavButton(
              key: const ValueKey('paged-project-list-next-page'),
              tooltip: widget.tooltipNextPage,
              icon: Icons.chevron_right_rounded,
              onPressed: canGoNext
                  ? () => _navigateToPage(effectivePage + 1, totalPages)
                  : null,
              isDesktop: isDesktop,
            ),
            const SizedBox(width: 4),
            _buildNavButton(
              key: const ValueKey('paged-project-list-last-page'),
              tooltip: widget.tooltipLastPage,
              icon: Icons.last_page_rounded,
              onPressed: canGoNext
                  ? () => _navigateToPage(totalPages, totalPages)
                  : null,
              isDesktop: isDesktop,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = _isDesktop(context);
    final totalPages = _calculateTotalPages();
    final effectivePage = _resolveEffectivePage(totalPages);

    final startIndex = totalPages == 0
        ? 0
        : (effectivePage - 1) * widget.pageSize;
    final endIndex = math.min(
      startIndex + widget.pageSize,
      widget.items.length,
    );
    final pageItems = (totalPages == 0 || startIndex >= widget.items.length)
        ? <T>[]
        : widget.items.sublist(startIndex, endIndex);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = math.max(
          0.0,
          constraints.maxWidth -
              (widget.padding is EdgeInsets
                  ? (widget.padding as EdgeInsets).horizontal
                  : 32.0),
        );

        final columns = resolveAdaptiveColumnCount(
          availableWidth: availableWidth,
          minItemWidth: widget.minItemWidth,
          maxItemWidth: widget.maxItemWidth,
          spacing: widget.spacing,
        );

        final isBounded = constraints.maxHeight.isFinite && !widget.shrinkWrap;

        Widget contentWidget;
        if (pageItems.isEmpty) {
          contentWidget =
              widget.emptyPlaceholder ??
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Text('暂无项目'),
                ),
              );
        } else {
          contentWidget = GridView.builder(
            key: const ValueKey('paged-project-list-grid'),
            padding: widget.padding,
            shrinkWrap: !isBounded,
            physics: isBounded
                ? const ClampingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: widget.spacing,
              mainAxisSpacing: widget.spacing,
              childAspectRatio: widget.childAspectRatio,
              mainAxisExtent: widget.itemExtent,
            ),
            itemCount: pageItems.length,
            itemBuilder: (context, index) {
              return widget.itemBuilder(
                context,
                pageItems[index],
                startIndex + index,
              );
            },
          );
        }

        if (isBounded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: contentWidget),
              _buildPaginationBar(
                context: context,
                effectivePage: effectivePage,
                totalPages: totalPages,
                isDesktop: isDesktop,
              ),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            contentWidget,
            _buildPaginationBar(
              context: context,
              effectivePage: effectivePage,
              totalPages: totalPages,
              isDesktop: isDesktop,
            ),
          ],
        );
      },
    );
  }
}

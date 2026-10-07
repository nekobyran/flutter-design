package com.example.kotlindesign.widgets

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.calculateEndPadding
import androidx.compose.foundation.layout.calculateStartPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.itemsIndexed
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.NavigateBefore
import androidx.compose.material.icons.automirrored.rounded.NavigateNext
import androidx.compose.material.icons.outlined.SkipNext
import androidx.compose.material.icons.outlined.SkipPrevious
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/**
 * Resolves how many equal-width columns fit inside an available width.
 */
fun resolveAdaptiveColumnCount(
    availableWidth: Float,
    minItemWidth: Float = 240f,
    maxItemWidth: Float = 360f,
    spacing: Float = 12f,
    minColumns: Int = 1,
    maxColumns: Int = 8,
): Int {
    if (availableWidth <= 0f) return minColumns
    var columns = (((availableWidth + spacing) / (minItemWidth + spacing)).toInt()).coerceAtLeast(1)
    fun itemWidth(cols: Int): Float = if (cols <= 1) availableWidth else (availableWidth - spacing * (cols - 1)) / cols
    while (columns < maxColumns && itemWidth(columns) > maxItemWidth) {
        columns++
    }
    return columns.coerceIn(minColumns, maxColumns)
}

/**
 * A non-infinite, paged list of project items.
 *
 * Features:
 * - Fixed items per page, customizable via [pageSize].
 * - Responsive adaptive column calculation for project cards based on available width.
 * - Bottom bar displaying current page / total pages.
 * - First page, Previous page, Next page, and Last page navigation buttons.
 * - Complete boundary handling, empty list support, and controlled [currentPage]
 *   with [onPageChanged] callback.
 */
@Composable
fun <T> AppPagedProjectList(
    items: List<T>,
    modifier: Modifier = Modifier,
    pageSize: Int = 6,
    currentPage: Int? = null,
    initialPage: Int = 1,
    onPageChanged: ((Int) -> Unit)? = null,
    emptyPlaceholder: @Composable (() -> Unit)? = null,
    minItemWidth: Dp = 240.dp,
    maxItemWidth: Dp = 360.dp,
    spacing: Dp = 12.dp,
    itemAspectRatio: Float = 1.2f,
    padding: PaddingValues = PaddingValues(16.dp),
    pageLabelBuilder: ((currentPage: Int, totalPages: Int) -> String)? = null,
    tooltipFirstPage: String = "第一页",
    tooltipPrevPage: String = "上一页",
    tooltipNextPage: String = "下一页",
    tooltipLastPage: String = "最后一页",
    itemContent: @Composable (item: T, index: Int) -> Unit,
) {
    require(pageSize > 0) { "pageSize must be greater than 0" }
    require(minItemWidth > 0.dp) { "minItemWidth must be positive" }
    require(maxItemWidth >= minItemWidth) { "maxItemWidth must not be below minItemWidth" }
    require(initialPage >= 1) { "initialPage must be at least 1" }

    var internalPage by remember(initialPage) { mutableIntStateOf(initialPage) }
    val totalPages = if (items.isEmpty()) 0 else ceil(items.size.toDouble() / pageSize).toInt()

    LaunchedEffect(totalPages, currentPage) {
        if (currentPage != null) {
            internalPage = currentPage
        } else if (totalPages > 0 && internalPage > totalPages) {
            internalPage = totalPages
        }
    }

    val effectivePage = if (totalPages == 0) {
        0
    } else {
        (currentPage ?: internalPage).coerceIn(1, totalPages)
    }

    fun navigateToPage(target: Int) {
        if (totalPages == 0) return
        val clamped = target.coerceIn(1, totalPages)
        if (clamped == effectivePage) return
        if (currentPage == null) {
            internalPage = clamped
        }
        onPageChanged?.invoke(clamped)
    }

    val startIndex = if (totalPages == 0) 0 else (effectivePage - 1) * pageSize
    val endIndex = min(startIndex + pageSize, items.size)
    val pageItems = if (totalPages == 0 || startIndex >= items.size) {
        emptyList()
    } else {
        items.subList(startIndex, endIndex)
    }

    val layoutDirection = LocalLayoutDirection.current
    val density = LocalDensity.current

    BoxWithConstraints(modifier = modifier.fillMaxSize()) {
        val horizontalPadding = padding.calculateStartPadding(layoutDirection) +
            padding.calculateEndPadding(layoutDirection)
        val availableWidthDp = max(0f, maxWidth.value - horizontalPadding.value)
        val columns = resolveAdaptiveColumnCount(
            availableWidth = availableWidthDp,
            minItemWidth = minItemWidth.value,
            maxItemWidth = maxItemWidth.value,
            spacing = spacing.value,
        )

        Column(modifier = Modifier.fillMaxSize()) {
            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
            ) {
                if (pageItems.isEmpty()) {
                    if (emptyPlaceholder != null) {
                        emptyPlaceholder()
                    } else {
                        Box(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(32.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(
                                text = "暂无项目",
                                style = MaterialTheme.typography.bodyLarge,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                        }
                    }
                } else {
                    LazyVerticalGrid(
                        columns = GridCells.Fixed(columns),
                        modifier = Modifier.fillMaxSize(),
                        contentPadding = padding,
                        horizontalArrangement = Arrangement.spacedBy(spacing),
                        verticalArrangement = Arrangement.spacedBy(spacing),
                    ) {
                        itemsIndexed(
                            items = pageItems,
                            key = { index, _ -> startIndex + index },
                        ) { index, item ->
                            Box(modifier = Modifier.aspectRatio(itemAspectRatio)) {
                                itemContent(item, startIndex + index)
                            }
                        }
                    }
                }
            }

            // Pagination bar
            val hasPages = totalPages > 0
            val canGoPrev = hasPages && effectivePage > 1
            val canGoNext = hasPages && effectivePage < totalPages
            val pageLabel = pageLabelBuilder?.invoke(effectivePage, totalPages)
                ?: "第 $effectivePage 页 / 共 $totalPages 页"

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                IconButton(
                    onClick = { navigateToPage(1) },
                    enabled = canGoPrev,
                    modifier = Modifier.sizeIn(minWidth = 48.dp, minHeight = 48.dp),
                ) {
                    Icon(
                        imageVector = Icons.Outlined.SkipPrevious,
                        contentDescription = tooltipFirstPage,
                    )
                }
                Spacer(Modifier.width(4.dp))
                IconButton(
                    onClick = { navigateToPage(effectivePage - 1) },
                    enabled = canGoPrev,
                    modifier = Modifier.sizeIn(minWidth = 48.dp, minHeight = 48.dp),
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.NavigateBefore,
                        contentDescription = tooltipPrevPage,
                    )
                }
                Text(
                    text = pageLabel,
                    modifier = Modifier.padding(horizontal = 16.dp),
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurface,
                )
                IconButton(
                    onClick = { navigateToPage(effectivePage + 1) },
                    enabled = canGoNext,
                    modifier = Modifier.sizeIn(minWidth = 48.dp, minHeight = 48.dp),
                ) {
                    Icon(
                        imageVector = Icons.AutoMirrored.Rounded.NavigateNext,
                        contentDescription = tooltipNextPage,
                    )
                }
                Spacer(Modifier.width(4.dp))
                IconButton(
                    onClick = { navigateToPage(totalPages) },
                    enabled = canGoNext,
                    modifier = Modifier.sizeIn(minWidth = 48.dp, minHeight = 48.dp),
                ) {
                    Icon(
                        imageVector = Icons.Outlined.SkipNext,
                        contentDescription = tooltipLastPage,
                    )
                }
            }
        }
    }
}

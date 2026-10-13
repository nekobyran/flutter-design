package com.example.kotlindesign.widgets

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.tween
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.constrainHeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/** Width constraints in dp; height overrides aspectRatio when both are supplied. */
@Immutable
data class AppResponsiveCardSizing(
    val minWidth: Dp = 180.dp,
    val preferredWidth: Dp = 260.dp,
    val maxWidth: Dp = 320.dp,
    val height: Dp? = null,
    val aspectRatio: Float? = null,
    val flex: Float = 1f,
) {
    init {
        require(minWidth.value > 0 && preferredWidth >= minWidth && maxWidth >= preferredWidth)
        require(height == null || height.value > 0)
        require(aspectRatio == null || aspectRatio > 0)
        require(flex > 0)
    }
}

private data class CardBounds(val x: Float, val y: Float, val width: Float, val height: Float)

/**
 * Compose counterpart of AppResponsiveGrid's per-card sizing.
 * Foundation Layout supplies measurement, clipping and RTL placement. The same
 * keyed composition survives row changes; the host supplies Material card content.
 * This asset composes every item and is intended for bounded card collections.
 */
@Composable
fun AppResponsiveCardGrid(
    itemCount: Int,
    itemSizing: (Int) -> AppResponsiveCardSizing,
    modifier: Modifier = Modifier,
    maxColumns: Int = 8,
    horizontalSpacing: Dp = 14.dp,
    verticalSpacing: Dp = 14.dp,
    defaultHeight: Dp = 184.dp,
    scaleWithText: Boolean = false,
    scrollState: ScrollState = rememberScrollState(),
    reducedMotion: Boolean = flutterDesignReducedMotion(),
    itemKey: (Int) -> Any = { it },
    content: @Composable (Int) -> Unit,
) {
    require(itemCount >= 0 && maxColumns > 0)
    val density = LocalDensity.current
    val bodySize = MaterialTheme.typography.bodyMedium.fontSize
    val textScale = if (scaleWithText) {
        max(1f, with(density) { bodySize.toDp().value / bodySize.value })
    } else 1f
    BoxWithConstraints(modifier) {
        val bounds = resolveCardBounds(
            maxWidth.value,
            List(itemCount) { index ->
                val sizing = itemSizing(index)
                sizing.copy(
                    minWidth = sizing.minWidth * textScale,
                    preferredWidth = sizing.preferredWidth * textScale,
                    maxWidth = sizing.maxWidth * textScale,
                    height = sizing.height?.times(textScale),
                )
            },
            maxColumns,
            horizontalSpacing.value,
            verticalSpacing.value,
            defaultHeight.value * textScale,
        )
        val motion = if (reducedMotion) snap<Float>() else tween(
            FlutterDesignMotion.GridReflowMillis,
            easing = FlutterDesignMotion.GridReflowEasing,
        )
        val animated = bounds.mapIndexed { index, rect ->
            key(itemKey(index)) {
                val x = animateFloatAsState(rect.x, motion, label = "card-x").value
                val y = animateFloatAsState(rect.y, motion, label = "card-y").value
                val w = animateFloatAsState(rect.width, motion, label = "card-width").value
                val h = animateFloatAsState(rect.height, motion, label = "card-height").value
                CardBounds(x, y, w, h)
            }
        }
        Layout(
            modifier = Modifier.verticalScroll(scrollState),
            content = {
                repeat(itemCount) { index ->
                    key(itemKey(index)) { Box { content(index) } }
                }
            },
        ) { measurables, constraints ->
            val placeables = measurables.mapIndexed { index, measurable ->
                val rect = animated[index]
                measurable.measure(Constraints.fixed(
                    rect.width.dp.roundToPx(),
                    rect.height.dp.roundToPx(),
                ))
            }
            val height = animated.maxOfOrNull { it.y + it.height } ?: 0f
            layout(constraints.maxWidth, constraints.constrainHeight(height.dp.roundToPx())) {
                placeables.forEachIndexed { index, placeable ->
                    val rect = animated[index]
                    placeable.placeRelative(rect.x.dp.roundToPx(), rect.y.dp.roundToPx())
                }
            }
        }
    }
}

// Same ordered-row scoring and bounded weighted water filling as FlutterDesign.
private fun resolveCardBounds(
    viewport: Float,
    sizes: List<AppResponsiveCardSizing>,
    maxColumns: Int,
    horizontalSpacing: Float,
    verticalSpacing: Float,
    defaultHeight: Float,
): List<CardBounds> {
    val bounds = mutableListOf<CardBounds>()
    var start = 0
    var y = 0f
    while (start < sizes.size) {
        var count = 1
        var bestScore = Float.POSITIVE_INFINITY
        var selected = emptyList<Float>()
        for (n in 1..min(maxColumns, sizes.size - start)) {
            val row = sizes.subList(start, start + n)
            val space = max(0f, viewport - horizontalSpacing * (n - 1))
            if (n > 1 && row.sumOf { min(it.minWidth.value, viewport).toDouble() } > space) break
            val widths = fitCardRow(row, space, viewport)
            val deviation = row.indices.sumOf { i ->
                val preferred = min(row[i].preferredWidth.value, viewport)
                if (preferred == 0f) 0.0 else (abs(widths[i] - preferred) / preferred).toDouble()
            }.toFloat() / n
            val score = deviation + if (viewport == 0f) 0f else (space - widths.sum()) / viewport
            if (score < bestScore) {
                bestScore = score
                count = n
                selected = widths
            }
        }
        var x = 0f
        var rowHeight = 0f
        repeat(count) { i ->
            val item = sizes[start + i]
            val width = selected[i]
            val height = item.height?.value ?: item.aspectRatio?.let { width / it } ?: defaultHeight
            bounds.add(CardBounds(x, y, width, height))
            x += width + horizontalSpacing
            rowHeight = max(rowHeight, height)
        }
        y += rowHeight + verticalSpacing
        start += count
    }
    return bounds
}

private fun fitCardRow(row: List<AppResponsiveCardSizing>, space: Float, viewport: Float): List<Float> {
    val mins = row.map { min(it.minWidth.value, viewport) }
    val maxs = row.map { min(it.maxWidth.value, viewport) }
    val widths = row.mapIndexed { i, item ->
        min(item.preferredWidth.value, viewport).coerceIn(mins[i], maxs[i])
    }.toMutableList()
    repeat(row.size + 1) {
        val delta = space - widths.sum()
        if (abs(delta) < .0001f) return widths
        val active = row.indices.filter { i -> if (delta > 0) widths[i] < maxs[i] else widths[i] > mins[i] }
        if (active.isEmpty()) return widths
        val totalFlex = active.sumOf { row[it].flex.toDouble() }.toFloat()
        active.forEach { i ->
            widths[i] = (widths[i] + delta * row[i].flex / totalFlex).coerceIn(mins[i], maxs[i])
        }
    }
    return widths
}

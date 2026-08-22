package com.example.kotlindesign.widgets

import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.hoverable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsHoveredAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.max

/**
 * Custom split-pane handle for a resizable two-pane layout.
 * It deliberately contains no animation, so reduced-motion behavior is inherently safe.
 *
 * @param ratio current leading-pane ratio in [minRatio, maxRatio].
 * @param availableExtentPx returns the current total resizable horizontal extent in px.
 */
@Composable
fun AdaptiveSplitHandle(
    ratio: Float,
    onRatioChange: (Float) -> Unit,
    availableExtentPx: () -> Float,
    modifier: Modifier = Modifier,
    minRatio: Float = 0.20f,
    maxRatio: Float = 0.80f,
    keyboardStep: Float = 0.02f,
    hitWidth: Dp = 48.dp,
    visualWidth: Dp = 4.dp,
    visualHeight: Dp = 60.dp,
) {
    require(minRatio in 0f..1f && maxRatio in 0f..1f && minRatio < maxRatio)

    val interactionSource = remember { MutableInteractionSource() }
    val hovered by interactionSource.collectIsHoveredAsState()
    val focused by interactionSource.collectIsFocusedAsState()
    val latestRatio by rememberUpdatedState(ratio)
    val latestOnRatioChange by rememberUpdatedState(onRatioChange)
    val latestExtentProvider by rememberUpdatedState(availableExtentPx)
    val scheme = MaterialTheme.colorScheme

    fun commit(value: Float) {
        latestOnRatioChange(value.coerceIn(minRatio, maxRatio))
    }

    Box(
        modifier
            .width(hitWidth)
            .fillMaxHeight()
            .hoverable(interactionSource)
            .focusable(interactionSource = interactionSource)
            .semantics {
                progressBarRangeInfo = ProgressBarRangeInfo(
                    current = ratio.coerceIn(minRatio, maxRatio),
                    range = minRatio..maxRatio,
                )
                setProgress { target ->
                    commit(target)
                    true
                }
            }
            .onPreviewKeyEvent { event ->
                if (event.type != KeyEventType.KeyDown) return@onPreviewKeyEvent false
                when (event.key) {
                    Key.DirectionLeft -> {
                        commit(ratio - keyboardStep)
                        true
                    }
                    Key.DirectionRight -> {
                        commit(ratio + keyboardStep)
                        true
                    }
                    else -> false
                }
            }
            .pointerInput(minRatio, maxRatio) {
                var dragRatio = latestRatio.coerceIn(minRatio, maxRatio)
                detectHorizontalDragGestures(
                    onDragStart = {
                        dragRatio = latestRatio.coerceIn(minRatio, maxRatio)
                    },
                    onHorizontalDrag = { _, dragAmount ->
                        val extent = max(latestExtentProvider(), 1f)
                        dragRatio = (dragRatio + dragAmount / extent).coerceIn(minRatio, maxRatio)
                        latestOnRatioChange(dragRatio)
                    },
                )
            }
            .drawBehind {
                val widthPx = visualWidth.toPx().coerceAtMost(size.width)
                val heightPx = visualHeight.toPx().coerceAtMost(size.height)
                val left = (size.width - widthPx) / 2f
                val top = (size.height - heightPx) / 2f
                drawRoundRect(
                    color = if (hovered || focused) scheme.primary else scheme.outlineVariant,
                    topLeft = Offset(left, top),
                    size = Size(widthPx, heightPx),
                    cornerRadius = CornerRadius(widthPx / 2f),
                )
            },
    )
}

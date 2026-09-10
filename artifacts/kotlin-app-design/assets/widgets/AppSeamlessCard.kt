package com.example.kotlindesign.widgets

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupProperties
import kotlin.math.roundToInt

private const val APP_SEAMLESS_CARD_ENTER_MILLIS = 280
private const val APP_SEAMLESS_CARD_EXIT_MILLIS = 240

enum class AppSeamlessCardPresentation {
    Modal,
    Card,
}

/**
 * FlutterDesign seamless source-surface -> target-surface container transform.
 *
 * The source's real window rectangle is captured at activation. A modal target
 * may use a scrim, while [AppSeamlessCardPresentation.Card] uses a non-focusable
 * popup sized only to the moving card so the rest of the page remains usable.
 * Source and target content keep their own fixed layout extents during the
 * transform; glyphs are never scaled with the moving container.
 *
 * When [presentation] is [AppSeamlessCardPresentation.Card], callers should pass
 * the measured target card [targetRect] in window coordinates.
 */
@Composable
fun AppSeamlessCard(
    child: @Composable () -> Unit,
    expandedContent: @Composable (dismiss: () -> Unit) -> Unit,
    modifier: Modifier = Modifier,
    presentation: AppSeamlessCardPresentation = AppSeamlessCardPresentation.Modal,
    targetRect: Rect? = null,
    sourceRadiusDp: Float = 24f,
    targetRadiusDp: Float = 30f,
    maxWidthDp: Float = 680f,
    maxHeightDp: Float = 640f,
    onExpandedChanged: (Boolean) -> Unit = {},
) {
    var sourceRect by remember { mutableStateOf(Rect.Zero) }
    var expanded by remember { mutableStateOf(false) }
    val sourceRadius = RoundedCornerShape(sourceRadiusDp.dp)

    Box(
        modifier = modifier
            .onGloballyPositioned { sourceRect = it.boundsInWindow() }
            .clip(sourceRadius)
            .clickable {
                if (sourceRect.width > 0f && sourceRect.height > 0f) {
                    expanded = true
                    onExpandedChanged(true)
                }
            },
    ) {
        Box(Modifier.graphicsLayer { alpha = if (expanded) 0f else 1f }) {
            child()
        }
    }

    if (expanded) {
        AppSeamlessCardOverlay(
            sourceRect = sourceRect,
            source = child,
            presentation = presentation,
            targetRect = targetRect,
            sourceRadiusDp = sourceRadiusDp,
            targetRadiusDp = targetRadiusDp,
            maxWidthDp = maxWidthDp,
            maxHeightDp = maxHeightDp,
            onDismissed = {
                expanded = false
                onExpandedChanged(false)
            },
            expandedContent = expandedContent,
        )
    }
}

@Composable
private fun AppSeamlessCardOverlay(
    sourceRect: Rect,
    source: @Composable () -> Unit,
    presentation: AppSeamlessCardPresentation,
    targetRect: Rect?,
    sourceRadiusDp: Float,
    targetRadiusDp: Float,
    maxWidthDp: Float,
    maxHeightDp: Float,
    onDismissed: () -> Unit,
    expandedContent: @Composable (dismiss: () -> Unit) -> Unit,
) {
    var targetVisible by remember { mutableStateOf(false) }
    var dismissRequested by remember { mutableStateOf(false) }
    val reduced = flutterDesignReducedMotion()
    val duration = if (reduced) 0 else if (dismissRequested) {
        APP_SEAMLESS_CARD_EXIT_MILLIS
    } else {
        APP_SEAMLESS_CARD_ENTER_MILLIS
    }
    val progress by animateFloatAsState(
        targetValue = if (targetVisible && !dismissRequested) 1f else 0f,
        animationSpec = tween(
            durationMillis = duration,
            easing = FlutterDesignMotion.EaseInOutCubic,
        ),
        finishedListener = { value ->
            if (dismissRequested && value <= 0f) onDismissed()
        },
        label = "app-seamless-card-progress",
    )

    fun dismiss() {
        if (!dismissRequested) dismissRequested = true
    }

    LaunchedEffect(Unit) {
        targetVisible = true
    }

    when (presentation) {
        AppSeamlessCardPresentation.Modal -> {
            Dialog(
                onDismissRequest = ::dismiss,
                properties = DialogProperties(
                    usePlatformDefaultWidth = false,
                    decorFitsSystemWindows = false,
                ),
            ) {
                val density = LocalDensity.current
                BoxWithConstraints(Modifier.fillMaxSize()) {
                    val viewportWidthPx = with(density) { maxWidth.toPx() }
                    val viewportHeightPx = with(density) { maxHeight.toPx() }
                    val edgePx = with(density) { 16.dp.toPx() }
                    val targetWidthPx = minOf(
                        viewportWidthPx - edgePx * 2f,
                        with(density) { maxWidthDp.dp.toPx() },
                    ).coerceAtLeast(1f)
                    val targetHeightPx = minOf(
                        viewportHeightPx - edgePx * 2f,
                        with(density) { maxHeightDp.dp.toPx() },
                    ).coerceAtLeast(1f)
                    val resolvedTarget = targetRect ?: Rect(
                        left = (viewportWidthPx - targetWidthPx) / 2f,
                        top = (viewportHeightPx - targetHeightPx) / 2f,
                        right = (viewportWidthPx + targetWidthPx) / 2f,
                        bottom = (viewportHeightPx + targetHeightPx) / 2f,
                    )

                    Surface(
                        modifier = Modifier
                            .fillMaxSize()
                            .clickable(onClick = ::dismiss),
                        color = MaterialTheme.colorScheme.scrim.copy(alpha = 0.30f * progress),
                    ) {}

                    AppSeamlessMovingSurface(
                        sourceRect = sourceRect,
                        targetRect = resolvedTarget,
                        source = source,
                        expandedContent = expandedContent,
                        dismiss = ::dismiss,
                        sourceRadiusDp = sourceRadiusDp,
                        targetRadiusDp = targetRadiusDp,
                        progress = progress,
                    )
                }
            }
        }

        AppSeamlessCardPresentation.Card -> {
            val density = LocalDensity.current
            val resolvedTarget = targetRect ?: sourceRect
            val currentRect = lerpRect(sourceRect, resolvedTarget, progress)
            val radiusDp = sourceRadiusDp + (targetRadiusDp - sourceRadiusDp) * progress
            val widthDp = with(density) { currentRect.width.toDp() }
            val heightDp = with(density) { currentRect.height.toDp() }

            Popup(
                alignment = Alignment.TopStart,
                offset = IntOffset(
                    currentRect.left.roundToInt(),
                    currentRect.top.roundToInt(),
                ),
                onDismissRequest = ::dismiss,
                properties = PopupProperties(
                    focusable = false,
                    dismissOnBackPress = false,
                    dismissOnClickOutside = false,
                ),
            ) {
                Surface(
                    modifier = Modifier.size(widthDp, heightDp),
                    shape = RoundedCornerShape(radiusDp.dp),
                    color = MaterialTheme.colorScheme.surfaceContainerHigh,
                    shadowElevation = (8f * progress).dp,
                ) {
                    AppSeamlessFixedContent(
                        sourceRect = sourceRect,
                        targetRect = resolvedTarget,
                        source = source,
                        expandedContent = expandedContent,
                        dismiss = ::dismiss,
                        progress = progress,
                    )
                }
            }
        }
    }
}

@Composable
private fun AppSeamlessMovingSurface(
    sourceRect: Rect,
    targetRect: Rect,
    source: @Composable () -> Unit,
    expandedContent: @Composable (dismiss: () -> Unit) -> Unit,
    dismiss: () -> Unit,
    sourceRadiusDp: Float,
    targetRadiusDp: Float,
    progress: Float,
) {
    val density = LocalDensity.current
    val currentRect = lerpRect(sourceRect, targetRect, progress)
    val radiusDp = sourceRadiusDp + (targetRadiusDp - sourceRadiusDp) * progress
    val widthDp = with(density) { currentRect.width.toDp() }
    val heightDp = with(density) { currentRect.height.toDp() }

    Surface(
        modifier = Modifier
            .offset {
                IntOffset(
                    currentRect.left.roundToInt(),
                    currentRect.top.roundToInt(),
                )
            }
            .size(widthDp, heightDp),
        shape = RoundedCornerShape(radiusDp.dp),
        color = MaterialTheme.colorScheme.surfaceContainerHigh,
        shadowElevation = (8f * progress).dp,
    ) {
        AppSeamlessFixedContent(
            sourceRect = sourceRect,
            targetRect = targetRect,
            source = source,
            expandedContent = expandedContent,
            dismiss = dismiss,
            progress = progress,
        )
    }
}

@Composable
private fun AppSeamlessFixedContent(
    sourceRect: Rect,
    targetRect: Rect,
    source: @Composable () -> Unit,
    expandedContent: @Composable (dismiss: () -> Unit) -> Unit,
    dismiss: () -> Unit,
    progress: Float,
) {
    val density = LocalDensity.current
    val sourceWidthDp = with(density) { sourceRect.width.toDp() }
    val sourceHeightDp = with(density) { sourceRect.height.toDp() }
    val targetWidthDp = with(density) { targetRect.width.toDp() }
    val targetHeightDp = with(density) { targetRect.height.toDp() }
    val sourceAlpha = 1f - ((progress - 0.08f) / 0.47f).coerceIn(0f, 1f)
    val detailAlpha = ((progress - 0.42f) / 0.50f).coerceIn(0f, 1f)
    val detailOffsetPx = with(density) { 8.dp.toPx() } * (1f - detailAlpha)

    Box(
        modifier = Modifier.fillMaxSize(),
        contentAlignment = Alignment.TopStart,
    ) {
        Box(
            modifier = Modifier
                .wrapContentSize(align = Alignment.TopStart, unbounded = true)
                .requiredSize(sourceWidthDp, sourceHeightDp)
                .graphicsLayer { alpha = sourceAlpha },
        ) {
            source()
        }
        Box(
            modifier = Modifier
                .wrapContentSize(align = Alignment.TopStart, unbounded = true)
                .requiredSize(targetWidthDp, targetHeightDp)
                .graphicsLayer {
                    alpha = detailAlpha
                    translationY = detailOffsetPx
                },
        ) {
            expandedContent(dismiss)
        }
    }
}

private fun lerpRect(start: Rect, end: Rect, progress: Float): Rect {
    return Rect(
        left = start.left + (end.left - start.left) * progress,
        top = start.top + (end.top - start.top) * progress,
        right = start.right + (end.right - start.right) * progress,
        bottom = start.bottom + (end.bottom - start.bottom) * progress,
    )
}

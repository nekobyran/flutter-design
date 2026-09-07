package com.example.kotlindesign.widgets

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlin.math.roundToInt

private const val APP_SEAMLESS_CARD_ENTER_MILLIS = 280
private const val APP_SEAMLESS_CARD_EXIT_MILLIS = 240

/**
 * FlutterDesign seamless source-card -> detail-surface container transform.
 *
 * The source's real window rectangle is captured at activation. The overlay is
 * laid out at its final size and uses transform/alpha for the morph, avoiding a
 * full-screen layout animation. Dismiss runs the same geometry in reverse.
 */
@Composable
fun AppSeamlessCard(
    child: @Composable () -> Unit,
    expandedContent: @Composable (dismiss: () -> Unit) -> Unit,
    modifier: Modifier = Modifier,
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
        animationSpec = tween(durationMillis = duration, easing = FlutterDesignMotion.EaseInOutCubic),
        finishedListener = { value ->
            if (dismissRequested && value <= 0f) onDismissed()
        },
        label = "app-seamless-card-progress",
    )

    fun dismiss() {
        if (!dismissRequested) dismissRequested = true
    }

    androidx.compose.runtime.LaunchedEffect(Unit) {
        targetVisible = true
    }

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
            val targetWidthPx = minOf(viewportWidthPx - edgePx * 2f, with(density) { maxWidthDp.dp.toPx() })
                .coerceAtLeast(1f)
            val targetHeightPx = minOf(viewportHeightPx - edgePx * 2f, with(density) { maxHeightDp.dp.toPx() })
                .coerceAtLeast(1f)
            val targetLeftPx = (viewportWidthPx - targetWidthPx) / 2f
            val targetTopPx = (viewportHeightPx - targetHeightPx) / 2f
            val targetWidthDp = with(density) { targetWidthPx.toDp() }
            val targetHeightDp = with(density) { targetHeightPx.toDp() }
            val startScaleX = (sourceRect.width / targetWidthPx).coerceAtLeast(0.01f)
            val startScaleY = (sourceRect.height / targetHeightPx).coerceAtLeast(0.01f)
            val startTranslationX = sourceRect.left - targetLeftPx
            val startTranslationY = sourceRect.top - targetTopPx
            val radiusDp = sourceRadiusDp + (targetRadiusDp - sourceRadiusDp) * progress

            Surface(
                modifier = Modifier.fillMaxSize().clickable(onClick = ::dismiss),
                color = MaterialTheme.colorScheme.scrim.copy(alpha = 0.30f * progress),
            ) {}

            Surface(
                modifier = Modifier
                    .align(Alignment.TopStart)
                    .graphicsLayer {
                        translationX = targetLeftPx + startTranslationX * (1f - progress)
                        translationY = targetTopPx + startTranslationY * (1f - progress)
                        scaleX = startScaleX + (1f - startScaleX) * progress
                        scaleY = startScaleY + (1f - startScaleY) * progress
                        transformOrigin = TransformOrigin(0f, 0f)
                    }
                    .size(targetWidthDp, targetHeightDp),
                shape = RoundedCornerShape(radiusDp.dp),
                color = MaterialTheme.colorScheme.surfaceContainerHigh,
                shadowElevation = (8f * progress).dp,
            ) {
                Box(Modifier.fillMaxSize()) {
                    Box(Modifier.fillMaxSize().graphicsLayer { alpha = 1f - (progress / 0.42f).coerceIn(0f, 1f) }) {
                        source()
                    }
                    Box(Modifier.fillMaxSize().graphicsLayer { alpha = ((progress - 0.18f) / 0.60f).coerceIn(0f, 1f) }) {
                        expandedContent(::dismiss)
                    }
                }
            }
        }
    }
}

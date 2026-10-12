package com.example.kotlindesign.widgets

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.hoverable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsHoveredAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.DisposableEffect
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.isShiftPressed
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.input.pointer.PointerEventType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch
import kotlin.math.max

/**
 * Reusable vertical split-ratio handle.
 *
 * Visual state animates 4dp -> 12dp wide and 60dp -> 64dp tall in 120ms.
 * Direct drag follows the pointer 1:1 after gesture recognition. Boundary
 * over-drag is visual only at 20%, capped to 24dp, and springs to zero on
 * release with stiffness 420 and damping-ratio ~= 0.732 (mass-1 equivalent
 * to damping 30).
 */
@Composable
fun AdaptiveSplitHandle(
    ratio: Float,
    onRatioChange: (Float) -> Unit,
    availableExtentPx: () -> Float,
    modifier: Modifier = Modifier,
    minRatio: Float = 1f / 7f,
    maxRatio: Float = 6f / 7f,
    resetRatio: Float = 0.30f,
    hitWidth: Dp = 48.dp,
) {
    require(minRatio in 0f..1f && maxRatio in 0f..1f && minRatio < maxRatio)

    val reduced = flutterDesignReducedMotion()
    val density = LocalDensity.current
    val overscrollLimitPx = with(density) { 24.dp.toPx() }
    val interactionSource = remember { MutableInteractionSource() }
    val hovered by interactionSource.collectIsHoveredAsState()
    val focused by interactionSource.collectIsFocusedAsState()
    var dragging by remember { mutableStateOf(false) }
    var keyboardActive by remember { mutableStateOf(false) }
    var hoverSuppressed by remember { mutableStateOf(false) }
    LaunchedEffect(focused) {
        if (!focused) keyboardActive = false
    }
    val lifecycleOwner = LocalLifecycleOwner.current
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_PAUSE || event == Lifecycle.Event.ON_RESUME) {
                dragging = false
                keyboardActive = false
                hoverSuppressed = true
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }
    var overscrollPx by remember { mutableFloatStateOf(0f) }
    val scope = rememberCoroutineScope()
    val latestRatio by rememberUpdatedState(ratio)
    val latestOnRatioChange by rememberUpdatedState(onRatioChange)
    val latestExtentProvider by rememberUpdatedState(availableExtentPx)
    val scheme = MaterialTheme.colorScheme
    val active = dragging || (focused && keyboardActive)
    val hovering = hovered && !hoverSuppressed && !active

    val visualWidth by animateDpAsState(
        targetValue = if (active) 12.dp else if (hovering) 8.dp else 4.dp,
        animationSpec = tween(
            durationMillis = if (reduced) 0 else 120,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "adaptive-split-handle-width",
    )
    val visualHeight by animateDpAsState(
        targetValue = if (active) 64.dp else if (hovering) 62.dp else 60.dp,
        animationSpec = tween(
            durationMillis = if (reduced) 0 else 120,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "adaptive-split-handle-height",
    )
    val visualColor by animateColorAsState(
        targetValue = if (active || hovering) scheme.primary else scheme.outlineVariant,
        animationSpec = tween(
            durationMillis = if (reduced) 0 else 120,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "adaptive-split-handle-color",
    )

    fun extent(): Float = max(latestExtentProvider(), 1f)

    fun commit(value: Float) {
        latestOnRatioChange(value.coerceIn(minRatio, maxRatio))
    }

    fun commitPx(deltaPx: Float) {
        commit(latestRatio + deltaPx / extent())
    }

    fun releaseOverscroll() {
        if (reduced) {
            overscrollPx = 0f
            return
        }
        val start = overscrollPx
        scope.launch {
            val anim = Animatable(start)
            anim.animateTo(
                targetValue = 0f,
                animationSpec = spring(
                    dampingRatio = 0.732f,
                    stiffness = 420f,
                ),
            ) {
                overscrollPx = value
            }
        }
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
                if (event.key !in listOf(Key.DirectionLeft, Key.DirectionRight, Key.MoveHome, Key.MoveEnd)) {
                    return@onPreviewKeyEvent false
                }
                keyboardActive = true
                hoverSuppressed = false
                val stepPx = with(density) {
                    (if (event.isShiftPressed) 32.dp else 8.dp).toPx()
                }
                when (event.key) {
                    Key.DirectionLeft -> {
                        commitPx(-stepPx)
                        true
                    }
                    Key.DirectionRight -> {
                        commitPx(stepPx)
                        true
                    }
                    Key.MoveHome -> {
                        commit(minRatio)
                        true
                    }
                    Key.MoveEnd -> {
                        commit(maxRatio)
                        true
                    }
                    else -> false
                }
            }
            .pointerInput(Unit) {
                awaitPointerEventScope {
                    while (true) {
                        val event = awaitPointerEvent()
                        if (event.type == PointerEventType.Move &&
                            event.changes.any { it.position != it.previousPosition }) {
                            hoverSuppressed = false
                        }
                    }
                }
            }
            .pointerInput(resetRatio, minRatio, maxRatio) {
                detectTapGestures(
                    onDoubleTap = {
                        commit(resetRatio)
                    },
                )
            }
            .pointerInput(minRatio, maxRatio, overscrollLimitPx) {
                var dragRatio = latestRatio.coerceIn(minRatio, maxRatio)
                detectHorizontalDragGestures(
                    onDragStart = {
                        keyboardActive = false
                        hoverSuppressed = false
                        dragging = true
                        dragRatio = latestRatio.coerceIn(minRatio, maxRatio)
                        overscrollPx = 0f
                    },
                    onDragCancel = {
                        dragging = false
                        hoverSuppressed = true
                        releaseOverscroll()
                    },
                    onDragEnd = {
                        dragging = false
                        hoverSuppressed = true
                        releaseOverscroll()
                    },
                    onHorizontalDrag = { _, dragAmount ->
                        val currentExtent = extent()
                        val raw = dragRatio + dragAmount / currentExtent
                        val clamped = raw.coerceIn(minRatio, maxRatio)
                        dragRatio = raw
                        latestOnRatioChange(clamped)
                        overscrollPx = ((raw - clamped) * currentExtent * 0.20f)
                            .coerceIn(-overscrollLimitPx, overscrollLimitPx)
                    },
                )
            }
            .drawBehind {
                val widthPx = visualWidth.toPx().coerceAtMost(size.width)
                val heightPx = visualHeight.toPx().coerceAtMost(size.height)
                val left = (size.width - widthPx) / 2f + overscrollPx
                val top = (size.height - heightPx) / 2f
                drawRoundRect(
                    color = visualColor,
                    topLeft = Offset(left, top),
                    size = Size(widthPx, heightPx),
                    cornerRadius = CornerRadius(widthPx / 2f),
                )
            },
    )
}

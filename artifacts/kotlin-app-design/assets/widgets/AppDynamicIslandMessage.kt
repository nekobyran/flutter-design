package com.example.kotlindesign.widgets

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.weight

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Notifications
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

/** Shared FlutterDesign/Android Dynamic Island message contract. */
object AppDynamicIslandMessageMotion {
    const val CompactWidthDp = 120f
    const val CompactHeightDp = 27f
    const val MessageWidthDp = 330f
    const val MessageHeightDp = 82f
    const val TopOffsetDp = 10f
    const val ContentEnterOffsetDp = 7f
    const val DisplayMillis = 5_000L
    const val ContentEnterMillis = 220L
    const val ContentExitMillis = 280L
    const val SpringStiffness = 0.10f
    const val SpringDamping = 0.68f
    const val ReverseMomentumRetention = 0.35f
    const val RetargetVelocityDistanceRatio = 0.20f
}

data class AppDynamicIslandMessageData(
    val appName: String = "Luma UI Lab",
    val title: String,
    val message: String,
    val displayMillis: Long = AppDynamicIslandMessageMotion.DisplayMillis,
)

/**
 * Dynamic Island message surface matching FlutterDesign's shared geometry and
 * WinIsland-derived spring contract. Text is laid out at its final 330x82dp
 * extent and is only clipped/faded/translated while the outer surface morphs;
 * glyphs are never scaled with the container.
 *
 * The platform adapter that displays this outside the app on Android owns the
 * special overlay permission and TYPE_APPLICATION_OVERLAY WindowManager layer.
 */
@Composable
fun AppDynamicIslandMessage(
    message: AppDynamicIslandMessageData?,
    modifier: Modifier = Modifier,
    retainCompactWhenIdle: Boolean = true,
    onDismiss: () -> Unit = {},
    onClick: (() -> Unit)? = null,
) {
    val density = LocalDensity.current
    val reduceMotion = flutterDesignReducedMotion()
    val width = remember { IslandSpring(AppDynamicIslandMessageMotion.CompactWidthDp) }
    val height = remember { IslandSpring(AppDynamicIslandMessageMotion.CompactHeightDp) }
    val radius = remember { IslandSpring(AppDynamicIslandMessageMotion.CompactHeightDp / 2f) }
    var widthDp by remember { mutableFloatStateOf(width.value) }
    var heightDp by remember { mutableFloatStateOf(height.value) }
    var radiusDp by remember { mutableFloatStateOf(radius.value) }
    var displayed by remember { mutableStateOf<AppDynamicIslandMessageData?>(message) }
    var enter by remember { mutableFloatStateOf(if (message == null) 0f else 1f) }
    var exit by remember { mutableFloatStateOf(1f) }

    LaunchedEffect(message) {
        val showing = message != null
        if (showing) displayed = message
        width.retarget(if (showing) AppDynamicIslandMessageMotion.MessageWidthDp else AppDynamicIslandMessageMotion.CompactWidthDp)
        height.retarget(if (showing) AppDynamicIslandMessageMotion.MessageHeightDp else AppDynamicIslandMessageMotion.CompactHeightDp)
        radius.retarget(if (showing) AppDynamicIslandMessageMotion.MessageHeightDp / 2f else AppDynamicIslandMessageMotion.CompactHeightDp / 2f)
        if (reduceMotion) {
            width.snap(); height.snap(); radius.snap()
            widthDp = width.value; heightDp = height.value; radiusDp = radius.value
            enter = if (showing) 1f else 0f
            exit = if (showing) 1f else 0f
        } else {
            val started = withFrameNanos { it }
            var last = started
            while (!width.isSettled || !height.isSettled || !radius.isSettled) {
                val now = withFrameNanos { it }
                val dt = (((now - last).coerceAtLeast(0L) / 1_000_000_000.0) * 60.0).toFloat().coerceIn(0.1f, 6f)
                last = now
                width.tick(dt); height.tick(dt); radius.tick(dt)
                widthDp = width.value; heightDp = height.value; radiusDp = radius.value
                if (showing) {
                    val elapsedMs = (now - started) / 1_000_000f
                    enter = easeOutCubic((elapsedMs / AppDynamicIslandMessageMotion.ContentEnterMillis).coerceIn(0f, 1f))
                } else {
                    val elapsedMs = (now - started) / 1_000_000f
                    exit = (1f - elapsedMs / AppDynamicIslandMessageMotion.ContentExitMillis).coerceIn(0f, 1f)
                }
            }
            if (!showing) displayed = null
        }
        if (showing && message != null) {
            delay(message.displayMillis.coerceAtLeast(400L))
            onDismiss()
        }
    }

    if (!retainCompactWhenIdle && displayed == null && message == null) return

    val surfaceModifier = modifier
        .requiredSize(widthDp.dp, heightDp.dp)
        .clip(RoundedCornerShape(radiusDp.dp))
        .background(Color.Black)
                .semantics {
            if (displayed != null) {
                liveRegion = LiveRegionMode.Polite
            }
            contentDescription = displayed?.let { "${it.appName}, ${it.title}, ${it.message}" } ?: "Dynamic Island message"
        }

        .let { base -> if (onClick != null) base.clickable(onClick = onClick) else base }

    Box(surfaceModifier, contentAlignment = Alignment.TopCenter) {
        val data = displayed ?: return@Box
        Box(
            Modifier
                .requiredSize(
                    AppDynamicIslandMessageMotion.MessageWidthDp.dp,
                    AppDynamicIslandMessageMotion.MessageHeightDp.dp,
                )
                .alpha((enter * exit).coerceIn(0f, 1f))
                .offsetPx(y = ((1f - enter) * AppDynamicIslandMessageMotion.ContentEnterOffsetDp * density.density).roundToInt()),
        ) {
            Row(
                Modifier.fillMaxSize(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Spacer(Modifier.width(18.dp))
                Box(
                    Modifier
                        .size(42.dp)
                        .clip(RoundedCornerShape(11.dp))
                        .background(Color.White.copy(alpha = 0.12f)),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(Icons.Rounded.Notifications, contentDescription = null, tint = Color.White)
                }
                Spacer(Modifier.width(12.dp))
                androidx.compose.foundation.layout.Column(Modifier.weight(1f)) {
                    Text(data.appName, color = Color.White.copy(alpha = 0.65f), style = MaterialTheme.typography.labelSmall, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(data.title, color = Color.White, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(data.message, color = Color.White.copy(alpha = 0.72f), style = MaterialTheme.typography.labelMedium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                Spacer(Modifier.width(18.dp))
            }
        }
    }
}

private fun Modifier.offsetPx(y: Int): Modifier = this.then(
    androidx.compose.ui.layout.layout { measurable, constraints ->
        val placeable = measurable.measure(constraints)
        layout(placeable.width, placeable.height) { placeable.placeRelative(0, y) }
    },
)

private class IslandSpring(initial: Float) {
    var value = initial
        private set
    private var velocity = 0f
    private var target = initial

    val isSettled: Boolean
        get() = abs(target - value) <= 0.04f && abs(velocity) <= 0.004f

    fun retarget(nextTarget: Float) {
        if (target == nextTarget) return
        target = nextTarget
        val distance = target - value
        if (abs(distance) <= Float.MIN_VALUE) return snap()
        var speed = abs(velocity)
        if (velocity * distance < 0f) speed *= AppDynamicIslandMessageMotion.ReverseMomentumRetention
        velocity = min(speed, abs(distance) * AppDynamicIslandMessageMotion.RetargetVelocityDistanceRatio) * if (distance < 0f) -1f else 1f
    }

    fun tick(dt: Float) {
        val force = (target - value) * AppDynamicIslandMessageMotion.SpringStiffness * dt
        velocity = (velocity + force) * AppDynamicIslandMessageMotion.SpringDamping.pow(dt)
        value += velocity * dt
        if (!value.isFinite() || !velocity.isFinite() || isSettled) snap()
    }

    fun snap() {
        value = target
        velocity = 0f
    }
}

private fun easeOutCubic(value: Float): Float = 1f - (1f - value).pow(3)

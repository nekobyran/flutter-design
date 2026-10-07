package com.example.kotlindesign.widgets

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * A Material capacity indicator displaying usage along a single circular arc.
 *
 * It renders only the highlighted arc of current usage without a full background ring.
 * The center displays the occupancy percentage and an optional title.
 * Colors strictly follow the Material ColorScheme hierarchy:
 * - primary, secondary, and tertiary for capacity level tiers (or primary default).
 * - The center plate is transparent unless containerColor is supplied.
 */
@Composable
fun AppCircularCapacityIndicator(
    progress: Float,
    modifier: Modifier = Modifier,
    title: String? = null,
    semanticsLabel: String? = null,
    size: Dp = 160.dp,
    strokeWidth: Dp = 12.dp,
    durationMillis: Int = 500,
    color: Color? = null,
    containerColor: Color? = null,
    titleColor: Color? = null,
    textColor: Color? = null,
) {
    val reduced = flutterDesignReducedMotion()
    val clampedTarget = progress.coerceIn(0f, 1f)
    val animatedProgress = remember { Animatable(clampedTarget) }

    LaunchedEffect(clampedTarget, reduced, durationMillis) {
        if (reduced || durationMillis <= 0) {
            animatedProgress.snapTo(clampedTarget)
        } else {
            animatedProgress.animateTo(
                targetValue = clampedTarget,
                animationSpec = tween(
                    durationMillis = durationMillis,
                    easing = FlutterDesignMotion.EaseOutCubic,
                ),
            )
        }
    }

    val currentProgress = animatedProgress.value.coerceIn(0f, 1f)
    val currentPercent = (currentProgress * 100f).roundToInt()
    val targetPercent = (clampedTarget * 100f).roundToInt()

    val scheme = MaterialTheme.colorScheme
    val arcColor = color ?: when {
        currentProgress >= 0.85f -> scheme.tertiary
        currentProgress >= 0.65f -> scheme.secondary
        else -> scheme.primary
    }
    val plateColor = containerColor ?: Color.Transparent
    val resolvedTitleColor = titleColor ?: scheme.secondary
    val resolvedTextColor = textColor ?: scheme.onSurface

    val label = semanticsLabel ?: if (title != null) {
        "$title: $targetPercent%"
    } else {
        "容量占用率: $targetPercent%"
    }

    val innerDiameter = max(0f, size.value - strokeWidth.value * 2 - 12f).dp

    Box(
        modifier = modifier
            .size(size)
            .semantics(mergeDescendants = true) {
                contentDescription = label
                stateDescription = "$targetPercent%"
            },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(modifier = Modifier.size(size)) {
            val strokePx = strokeWidth.toPx()
            val canvasSize = this.size
            val radius = (minOf(canvasSize.width, canvasSize.height) - strokePx) / 2f
            if (radius > 0f && currentProgress > 0f && strokePx > 0f) {
                val centerOffset = Offset(canvasSize.width / 2f, canvasSize.height / 2f)
                val topLeft = Offset(centerOffset.x - radius, centerOffset.y - radius)
                val arcSize = Size(radius * 2f, radius * 2f)
                val sweepAngle = 360f * currentProgress

                drawArc(
                    color = arcColor,
                    startAngle = -90f,
                    sweepAngle = sweepAngle,
                    useCenter = false,
                    topLeft = topLeft,
                    size = arcSize,
                    style = Stroke(width = strokePx, cap = StrokeCap.Round),
                )
            }
        }

        if (innerDiameter > 0.dp) {
            Box(
                modifier = Modifier
                    .size(innerDiameter)
                    .clip(CircleShape)
                    .background(plateColor, CircleShape),
                contentAlignment = Alignment.Center,
            ) {
                Column(
                    horizontalAlignment = Alignment.CenterHorizontally,
                    modifier = Modifier.padding(horizontal = 8.dp),
                ) {
                    Text(
                        text = "$currentPercent%",
                        style = MaterialTheme.typography.headlineMedium,
                        fontWeight = FontWeight.Bold,
                        color = resolvedTextColor,
                    )
                    if (title != null) {
                        Spacer(Modifier.height(2.dp))
                        Text(
                            text = title,
                            style = MaterialTheme.typography.labelMedium,
                            fontWeight = FontWeight.SemiBold,
                            color = resolvedTitleColor,
                            textAlign = TextAlign.Center,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
            }
        }
    }
}

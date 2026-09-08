package example.design.widgets

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Custom-drawn information control for visualizations that have no Material equivalent.
 * Do not use it to replace buttons, sliders, progress indicators, menus, or other existing primitives.
 */
@Composable
fun AppCustomPaintedSignal(
    progress: Float,
    label: String,
    modifier: Modifier = Modifier,
) {
    val value = progress.coerceIn(0f, 1f)
    val scheme = MaterialTheme.colorScheme
    Box(
        modifier = modifier
            .size(width = 176.dp, height = 112.dp)
            .semantics {
                contentDescription = label
                progressBarRangeInfo = androidx.compose.ui.semantics.ProgressBarRangeInfo(value, 0f..1f)
            },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.matchParentSize()) {
            val center = Offset(size.width / 2f, size.height / 2f + 2.dp.toPx())
            val radius = 42.dp.toPx()
            val strokeWidth = 9.dp.toPx()
            val startDegrees = 140f
            val sweepDegrees = 260f
            val arcRect = Rect(
                offset = Offset(center.x - radius, center.y - radius),
                size = Size(radius * 2f, radius * 2f),
            )
            drawArc(
                color = scheme.onSurface.copy(alpha = 0.12f),
                startAngle = startDegrees,
                sweepAngle = sweepDegrees,
                useCenter = false,
                topLeft = arcRect.topLeft,
                size = arcRect.size,
                style = Stroke(width = strokeWidth, cap = StrokeCap.Round),
            )
            drawArc(
                color = scheme.primary,
                startAngle = startDegrees,
                sweepAngle = sweepDegrees * value,
                useCenter = false,
                topLeft = arcRect.topLeft,
                size = arcRect.size,
                style = Stroke(width = strokeWidth, cap = StrokeCap.Round),
            )
            val angle = (startDegrees + sweepDegrees * value) * PI.toFloat() / 180f
            val knob = center + Offset(cos(angle), sin(angle)) * radius
            drawCircle(scheme.primaryContainer, radius = 5.5.dp.toPx(), center = knob)
            drawCircle(scheme.onPrimaryContainer, radius = 3.2.dp.toPx(), center = knob)
        }
        Text(text = "${(value * 100).toInt()}%", style = MaterialTheme.typography.titleLarge)
    }
}

package example.design.widgets

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

private const val SidebarViewportFraction = 0.28f
private val SidebarMinWidth = 248.dp
private val SidebarMaxWidth = 428.dp
private const val SidebarParallaxFactor = 0.5f
private const val SidebarOpenMs = 192
private const val SidebarCloseMs = 160

/**
 * Large-screen contextual left sidebar synchronized with the Flutter design contract.
 * Header/title/back controls must live outside this composable so their global position stays fixed.
 */
@Composable
fun AppSidebarLayout(
    expanded: Boolean,
    sidebar: @Composable () -> Unit,
    content: @Composable () -> Unit,
    modifier: Modifier = Modifier,
) {
    BoxWithConstraints(modifier = modifier.fillMaxSize()) {
        val width = (maxWidth * SidebarViewportFraction)
            .coerceIn(SidebarMinWidth, SidebarMaxWidth)
        val progress = remember { Animatable(if (expanded) 1f else 0f) }
        LaunchedEffect(expanded) {
            progress.animateTo(
                targetValue = if (expanded) 1f else 0f,
                animationSpec = tween(if (expanded) SidebarOpenMs else SidebarCloseMs),
            )
        }
        val edge = MaterialTheme.colorScheme.outlineVariant
        val surface = MaterialTheme.colorScheme.surfaceContainerLow

        Box(Modifier.fillMaxSize()) {
            Box(
                Modifier
                    .width(width)
                    .graphicsLayer {
                        translationX = -width.toPx() * SidebarParallaxFactor * (1f - progress.value)
                    }
                    .drawBehind {
                        drawRect(surface)
                        drawRect(
                            color = edge.copy(alpha = 0.40f),
                            topLeft = androidx.compose.ui.geometry.Offset(size.width - 1.dp.toPx(), 0f),
                            size = androidx.compose.ui.geometry.Size(1.dp.toPx(), size.height),
                        )
                    },
            ) {
                sidebar()
            }
            Box(
                Modifier
                    .fillMaxSize()
                    .graphicsLayer { translationX = width.toPx() * progress.value },
            ) {
                content()
            }
        }
    }
}

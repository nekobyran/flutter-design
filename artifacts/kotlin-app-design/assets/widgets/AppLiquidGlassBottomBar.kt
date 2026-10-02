package com.example.kotlindesign.widgets

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp

@Composable
fun AppLiquidGlassBottomBar(
    destinations: List<AppDestination>,
    selectedIndex: Int,
    onDestinationSelected: (Int) -> Unit,
    modifier: Modifier = Modifier,
) {
    require(destinations.isNotEmpty())
    require(selectedIndex in destinations.indices)

    val reducedMotion = flutterDesignReducedMotion()
    val scheme = MaterialTheme.colorScheme
    val outerShape = RoundedCornerShape(999.dp)

    Surface(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 12.dp),
        shape = outerShape,
        color = Color.Transparent,
        border = BorderStroke(
            width = 1.dp,
            brush = Brush.linearGradient(
                listOf(
                    scheme.surfaceBright.copy(alpha = 0.78f),
                    scheme.surfaceBright.copy(alpha = 0.12f),
                    scheme.outlineVariant.copy(alpha = 0.34f),
                    scheme.surfaceBright.copy(alpha = 0.42f),
                ),
            ),
        ),
        shadowElevation = 8.dp,
    ) {
        BoxWithConstraints(
            Modifier
                .background(
                    Brush.linearGradient(
                        listOf(
                            scheme.surfaceBright.copy(alpha = 0.48f),
                            scheme.surface.copy(alpha = 0.34f),
                            scheme.surfaceContainerHighest.copy(alpha = 0.42f),
                        ),
                    ),
                )
                .padding(5.dp),
        ) {
            val itemWidth = maxWidth / destinations.size
            val targetOffset = itemWidth * selectedIndex
            val lensOffset by animateDpAsState(
                targetValue = targetOffset,
                animationSpec = tween(
                    durationMillis = if (reducedMotion) 0 else FlutterDesignMotion.NavigationIndicatorMillis,
                    easing = FlutterDesignMotion.NavigationIndicatorEasing,
                ),
                label = "liquid-glass-lens",
            )

            Surface(
                modifier = Modifier
                    .offset(x = lensOffset)
                    .size(width = itemWidth, height = 58.dp),
                shape = RoundedCornerShape(999.dp),
                color = Color.Transparent,
                border = BorderStroke(
                    width = 1.dp,
                    brush = Brush.verticalGradient(
                        listOf(
                            scheme.surfaceBright.copy(alpha = 0.86f),
                            scheme.surfaceBright.copy(alpha = 0.18f),
                            scheme.outlineVariant.copy(alpha = 0.28f),
                            scheme.surfaceBright.copy(alpha = 0.50f),
                        ),
                    ),
                ),
                shadowElevation = 4.dp,
            ) {
                Box(
                    Modifier.background(
                        Brush.verticalGradient(
                            listOf(
                                scheme.surfaceBright.copy(alpha = 0.34f),
                                scheme.primary.copy(alpha = 0.12f),
                                scheme.surface.copy(alpha = 0.28f),
                            ),
                        ),
                    ),
                )
            }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .size(height = 58.dp, width = maxWidth),
            ) {
                destinations.forEachIndexed { index, destination ->
                    val selected = index == selectedIndex
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .clip(RoundedCornerShape(999.dp))
                            .semantics {
                                this.selected = selected
                                role = Role.Tab
                            }
                            .clickable { onDestinationSelected(index) },
                        contentAlignment = Alignment.Center,
                    ) {
                        androidx.compose.foundation.layout.Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                        ) {
                            Icon(
                                imageVector = if (selected) destination.selectedIcon else destination.icon,
                                contentDescription = destination.label,
                                tint = if (selected) scheme.onSurface else scheme.onSurfaceVariant,
                                modifier = Modifier.size(22.dp),
                            )
                            Text(
                                text = destination.label,
                                color = if (selected) scheme.onSurface else scheme.onSurfaceVariant,
                                style = MaterialTheme.typography.labelSmall,
                                fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                                maxLines = 1,
                            )
                        }
                    }
                }
            }
        }
    }
}

package com.example.kotlindesign.widgets

import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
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
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.kyant.backdrop.Backdrop
import com.kyant.backdrop.backdrops.layerBackdrop
import com.kyant.backdrop.backdrops.rememberLayerBackdrop
import com.kyant.backdrop.drawBackdrop
import com.kyant.backdrop.effects.blur
import com.kyant.backdrop.effects.lens
import com.kyant.backdrop.effects.vibrancy

/** One mounted page supplies the live background; only navigation draws glass. */
@Composable
fun AppLiquidGlassPage(
    body: @Composable () -> Unit,
    bottomNavigationBar: @Composable (Backdrop) -> Unit,
    modifier: Modifier = Modifier,
) {
    val backdrop = rememberLayerBackdrop()
    Box(modifier.fillMaxSize()) {
        Box(Modifier.fillMaxSize().layerBackdrop(backdrop)) { body() }
        Box(Modifier.align(Alignment.BottomCenter)) {
            bottomNavigationBar(backdrop)
        }
    }
}

/**
 * Requires io.github.kyant0:backdrop:1.0.6. Upstream provides blur on API 31+
 * and lens refraction on API 33+; older Android versions do not render those
 * effects. Supply the page backdrop, never capture this bar into itself.
 */
@Composable
fun AppLiquidGlassBottomBar(
    destinations: List<AppDestination>,
    selectedIndex: Int,
    onDestinationSelected: (Int) -> Unit,
    backdrop: Backdrop,
    modifier: Modifier = Modifier,
) {
    require(destinations.isNotEmpty())
    require(selectedIndex in destinations.indices)

    val reducedMotion = flutterDesignReducedMotion()
    val scheme = MaterialTheme.colorScheme
    val shape = RoundedCornerShape(999.dp)
    BoxWithConstraints(
        modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 16.dp, vertical = 12.dp)
            .drawBackdrop(
                backdrop = backdrop,
                shape = { shape },
                effects = {
                    vibrancy()
                    blur(3f.dp.toPx())
                    lens(24f.dp.toPx(), 24f.dp.toPx())
                },
                onDrawSurface = { drawRect(scheme.surface.copy(alpha = 0.18f)) },
            )
            .padding(5.dp),
    ) {
        val itemWidth = maxWidth / destinations.size
        val indicatorOffset by animateDpAsState(
            targetValue = itemWidth * selectedIndex,
            animationSpec = tween(
                durationMillis = if (reducedMotion) 0 else FlutterDesignMotion.NavigationIndicatorMillis,
                easing = FlutterDesignMotion.NavigationIndicatorEasing,
            ),
            label = "liquid-glass-navigation-indicator",
        )
        Surface(
            modifier = Modifier
                .offset(x = indicatorOffset)
                .size(width = itemWidth, height = 58.dp),
            shape = shape,
            color = scheme.primaryContainer,
        ) {}
        Row(Modifier.fillMaxWidth().height(58.dp)) {
            destinations.forEachIndexed { index, destination ->
                val isSelected = index == selectedIndex
                val contentColor = if (isSelected) scheme.onPrimaryContainer else scheme.onSurfaceVariant
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .fillMaxHeight()
                        .clip(shape)
                        .semantics {
                            selected = isSelected
                            role = Role.Tab
                        }
                        .clickable { onDestinationSelected(index) },
                    contentAlignment = Alignment.Center,
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(
                            imageVector = if (isSelected) destination.selectedIcon else destination.icon,
                            contentDescription = null,
                            tint = contentColor,
                            modifier = Modifier.size(22.dp),
                        )
                        Text(
                            text = destination.label,
                            color = contentColor,
                            style = MaterialTheme.typography.labelSmall,
                            fontWeight = if (isSelected) FontWeight.Bold else FontWeight.Medium,
                            maxLines = 1,
                        )
                    }
                }
            }
        }
    }
}

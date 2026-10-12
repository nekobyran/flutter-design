package com.example.kotlindesign.widgets

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import kotlin.math.abs
import kotlin.math.roundToInt

val DefaultAppDropdownCornerRadius: Dp = 3.dp
val MaxAppDropdownCornerRadius: Dp = 4.dp

val LocalAppCardMorphProgress = compositionLocalOf { 1f }
val LocalAppStaggeredFadeInteractive = compositionLocalOf { true }

/**
 * Linearly interpolate between two [Rect] instances by [fraction].
 */
fun lerpAnchoredRect(start: Rect, end: Rect, fraction: Float): Rect {
    return Rect(
        left = start.left + (end.left - start.left) * fraction,
        top = start.top + (end.top - start.top) * fraction,
        right = start.right + (end.right - start.right) * fraction,
        bottom = start.bottom + (end.bottom - start.bottom) * fraction,
    )
}

/**
 * Transition that animates opacity (fade) and vertical expansion/collapse.
 * Kept for backward compatibility.
 */
@Composable
fun AppFadeExpandTransition(
    visible: Boolean,
    modifier: Modifier = Modifier,
    animateOnMount: Boolean = false,
    enterDurationMillis: Int = 180,
    exitDurationMillis: Int = 150,
    onDismissFinished: (() -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    val reducedMotion = flutterDesignReducedMotion()
    val progress = remember {
        Animatable(if (visible && !animateOnMount) 1f else 0f)
    }
    var mounted by remember { mutableStateOf(visible) }

    LaunchedEffect(visible, reducedMotion) {
        if (reducedMotion) {
            progress.snapTo(if (visible) 1f else 0f)
            mounted = visible
            if (!visible) {
                onDismissFinished?.invoke()
            }
            return@LaunchedEffect
        }
        if (visible) {
            mounted = true
            progress.animateTo(
                targetValue = 1f,
                animationSpec = tween(
                    durationMillis = enterDurationMillis,
                    easing = FlutterDesignMotion.EaseOutCubic,
                ),
            )
        } else if (mounted) {
            progress.animateTo(
                targetValue = 0f,
                animationSpec = tween(
                    durationMillis = exitDurationMillis,
                    easing = FlutterDesignMotion.EaseInCubic,
                ),
            )
            mounted = false
            onDismissFinished?.invoke()
        }
    }

    if (!mounted && progress.value == 0f) return

    val factor = progress.value.coerceIn(0f, 1f)
    Box(
        modifier = modifier
            .layout { measurable, constraints ->
                val placeable = measurable.measure(constraints)
                val animatedHeight = (placeable.height * factor).roundToInt()
                layout(placeable.width, animatedHeight) {
                    placeable.placeWithLayer(0, 0) {
                        alpha = factor
                        clip = true
                    }
                }
            }
            .clipToBounds(),
    ) {
        content()
    }
}

/**
 * Public transition that morphs seamlessly from a trigger card's source rectangle [sourceRect]
 * to the final menu rectangle [targetRect] (or the measured layout bounds) using [lerpAnchoredRect].
 *
 * Corner radius defaults to 3dp and is strictly capped at 4dp ([cornerRadius]), remaining constant
 * throughout the entire animation. Content is laid out at its final size without text scaling;
 * the geometric reveal is achieved strictly via clip, translation, and rounded path.
 * Under reduced motion, it settles immediately at the target state. On dismissal, it plays an
 * isomorphic reverse frame animation back to [sourceRect].
 */
@Composable
fun AppCardMorphRevealTransition(
    visible: Boolean,
    sourceRect: Rect,
    modifier: Modifier = Modifier,
    targetRect: Rect? = null,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
    animateOnMount: Boolean = false,
    enterDurationMillis: Int = 200,
    exitDurationMillis: Int = 180,
    onDismissFinished: (() -> Unit)? = null,
    content: @Composable () -> Unit,
) {
    val reducedMotion = flutterDesignReducedMotion()
    val progress = remember {
        Animatable(if (visible && !animateOnMount) 1f else 0f)
    }
    var mounted by remember { mutableStateOf(visible) }

    LaunchedEffect(visible, reducedMotion) {
        if (reducedMotion) {
            progress.snapTo(if (visible) 1f else 0f)
            mounted = visible
            if (!visible) {
                onDismissFinished?.invoke()
            }
            return@LaunchedEffect
        }
        if (visible) {
            mounted = true
            progress.animateTo(
                targetValue = 1f,
                animationSpec = tween(
                    durationMillis = enterDurationMillis,
                    easing = FlutterDesignMotion.EaseOutCubic,
                ),
            )
        } else if (mounted) {
            progress.animateTo(
                targetValue = 0f,
                animationSpec = tween(
                    durationMillis = exitDurationMillis,
                    easing = FlutterDesignMotion.EaseInCubic,
                ),
            )
            mounted = false
            onDismissFinished?.invoke()
        }
    }

    if (!mounted && progress.value == 0f) return

    val currentProgress = progress.value.coerceIn(0f, 1f)
    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)

    Box(
        modifier = modifier
            .layout { measurable, constraints ->
                val placeable = measurable.measure(constraints)
                val fullWidth = placeable.width.toFloat()
                val fullHeight = placeable.height.toFloat()
                val resolvedTarget = targetRect ?: Rect(0f, 0f, fullWidth, fullHeight)
                val resolvedSource = if (sourceRect == Rect.Zero) {
                    Rect(0f, 0f, fullWidth, 40.dp.toPx().coerceAtMost(fullHeight))
                } else {
                    sourceRect
                }
                val currentRect = lerpAnchoredRect(resolvedSource, resolvedTarget, currentProgress)

                layout(placeable.width, placeable.height) {
                    placeable.placeWithLayer(0, 0) {
                        clip = true
                        shape = object : Shape {
                            override fun createOutline(
                                size: Size,
                                layoutDirection: LayoutDirection,
                                density: Density,
                            ): Outline {
                                val rPx = with(density) { effectiveRadius.toPx() }
                                val path = Path().apply {
                                    addRoundRect(
                                        RoundRect(
                                            rect = currentRect,
                                            cornerRadius = CornerRadius(rPx, rPx),
                                        ),
                                    )
                                }
                                return Outline.Generic(path)
                            }
                        }
                    }
                }
            },
    ) {
        CompositionLocalProvider(LocalAppCardMorphProgress provides currentProgress) {
            content()
        }
    }
}

/**
 * Calculates the staggered opacity of a menu item based on its index distance from [selectedIndex].
 * The selected item ([index] == [selectedIndex]) has an alpha of 1.0 throughout.
 * Other items fade in progressively with closer items appearing first.
 */
fun calculateStaggeredAlpha(
    progress: Float,
    index: Int,
    selectedIndex: Int,
    totalItems: Int = 1,
): Float {
    val clampedProgress = progress.coerceIn(0f, 1f)
    if (clampedProgress <= 0f) return if (index == selectedIndex) 1f else 0f
    if (clampedProgress >= 1f) return 1f

    val distance = abs(index - selectedIndex)
    if (distance == 0) return 1f

    val maxPossibleDistance = maxOf(1, totalItems - 1)
    val delayStep = 0.45f / maxPossibleDistance.toFloat()
    val start = ((distance - 1) * delayStep).coerceAtMost(0.6f)
    val window = 0.4f
    val end = (start + window).coerceAtMost(1f)

    if (clampedProgress <= start) return 0f
    if (clampedProgress >= end) return 1f
    return (clampedProgress - start) / (end - start)
}

/**
 * Public staggered fade reveal component for menu items.
 *
 * Items fade in/out based on distance from [selectedIndex], with the closest items
 * appearing first. The selected item remains fully opaque.
 * Supports explicit [progress] or reads [LocalAppCardMorphProgress] automatically.
 * Under reduced motion, items immediately snap to full opacity.
 */
@Composable
fun AppStaggeredFadeReveal(
    index: Int,
    selectedIndex: Int,
    modifier: Modifier = Modifier,
    totalItems: Int = 1,
    progress: Float? = null,
    content: @Composable () -> Unit,
) {
    val morphProgress = progress ?: LocalAppCardMorphProgress.current
    val reducedMotion = flutterDesignReducedMotion()

    val itemAlpha = if (reducedMotion) {
        if (morphProgress > 0f) 1f else 0f
    } else {
        calculateStaggeredAlpha(
            progress = morphProgress,
            index = index,
            selectedIndex = selectedIndex,
            totalItems = totalItems,
        )
    }

    Box(
        modifier = modifier.graphicsLayer {
            alpha = itemAlpha
        },
    ) {
        CompositionLocalProvider(
            LocalAppStaggeredFadeInteractive provides (itemAlpha > 0f),
        ) {
            content()
        }
    }
}

/**
 * Overload of [AppStaggeredFadeReveal] driven by a [visible] boolean state.
 */
@Composable
fun AppStaggeredFadeReveal(
    visible: Boolean,
    index: Int,
    selectedIndex: Int,
    modifier: Modifier = Modifier,
    totalItems: Int = 1,
    enterDurationMillis: Int = 200,
    exitDurationMillis: Int = 180,
    content: @Composable () -> Unit,
) {
    val reducedMotion = flutterDesignReducedMotion()
    val progress = remember { Animatable(if (visible) 1f else 0f) }

    LaunchedEffect(visible, reducedMotion) {
        if (reducedMotion) {
            progress.snapTo(if (visible) 1f else 0f)
            return@LaunchedEffect
        }
        if (visible) {
            progress.animateTo(
                targetValue = 1f,
                animationSpec = tween(
                    durationMillis = enterDurationMillis,
                    easing = FlutterDesignMotion.EaseOutCubic,
                ),
            )
        } else {
            progress.animateTo(
                targetValue = 0f,
                animationSpec = tween(
                    durationMillis = exitDurationMillis,
                    easing = FlutterDesignMotion.EaseInCubic,
                ),
            )
        }
    }

    AppStaggeredFadeReveal(
        progress = progress.value,
        index = index,
        selectedIndex = selectedIndex,
        modifier = modifier,
        totalItems = totalItems,
        content = content,
    )
}

/**
 * Custom [PopupPositionProvider] that aligns the menu's left edge in-place with the trigger's left edge
 * and places the menu's top edge at the resolved [menuTopPx] so that the selected menu item's screen
 * position and size match the trigger card exactly while the card stays inside the window bounds.
 */
class AppAnchoredDropdownPositionProvider(
    private val menuTopPx: Int = 0,
) : PopupPositionProvider {
    override fun calculatePosition(
        anchorBounds: IntRect,
        windowSize: IntSize,
        layoutDirection: LayoutDirection,
        popupContentSize: IntSize,
    ): IntOffset {
        val rawX = anchorBounds.left
        val maxX = (windowSize.width - popupContentSize.width).coerceAtLeast(0)
        val x = rawX.coerceIn(0, maxX)
        val y = menuTopPx.coerceAtLeast(0)

        return IntOffset(x, y)
    }
}

/**
 * Trigger card for [AppAnchoredDropdown].
 *
 * Renders exactly the same surface as the dropdown menu card: surfaceContainer fill, 1dp
 * outlineVariant border, min height 40dp and the shared micro corner radius (default 3dp,
 * capped at 4dp). Use it so the card can grow into the menu without any visible seam.
 */
@Composable
fun AppAnchoredDropdownTriggerCard(
    label: String,
    expanded: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    leadingIcon: (@Composable () -> Unit)? = null,
    enabled: Boolean = true,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
) {
    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)
    val shape = RoundedCornerShape(effectiveRadius)
    val labelColor = if (enabled) {
        MaterialTheme.colorScheme.onSurface
    } else {
        MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f)
    }
    val iconColor = if (enabled) {
        MaterialTheme.colorScheme.onSurfaceVariant
    } else {
        MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f)
    }

    Surface(
        modifier = modifier
            .clip(shape)
            .clickable(enabled = enabled, onClick = onClick),
        shape = shape,
        color = MaterialTheme.colorScheme.surfaceContainer,
        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant),
    ) {
        Row(
            modifier = Modifier
                .heightIn(min = 40.dp)
                .padding(horizontal = 12.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (leadingIcon != null) {
                Box(
                    modifier = Modifier.size(18.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    leadingIcon()
                }
                Spacer(Modifier.width(8.dp))
            }
            Text(
                text = label,
                modifier = Modifier.weight(1f),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.bodyMedium,
                color = labelColor,
            )
            Spacer(Modifier.width(8.dp))
            Box(
                modifier = Modifier
                    .size(20.dp)
                    .graphicsLayer {
                        rotationZ = if (expanded) 180f else 0f
                    },
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = Icons.Filled.ArrowDropDown,
                    contentDescription = null,
                    tint = iconColor,
                )
            }
        }
    }
}

/**
 * Reusable dropdown menu item row matching FlutterDesign specifications without using Material3 DropdownMenuItem.
 */
@Composable
fun AppAnchoredDropdownItem(
    text: @Composable () -> Unit,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    leadingIcon: (@Composable () -> Unit)? = null,
    trailingIcon: (@Composable () -> Unit)? = null,
    enabled: Boolean = true,
    contentPadding: PaddingValues = PaddingValues(horizontal = 12.dp, vertical = 8.dp),
    minHeight: Dp = 40.dp,
) {
    val interactive = LocalAppStaggeredFadeInteractive.current
    val canInteract = enabled && interactive
    val contentColor = if (enabled) {
        MaterialTheme.colorScheme.onSurface
    } else {
        MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f)
    }

    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = minHeight)
            .clickable(enabled = canInteract, onClick = onClick)
            .padding(contentPadding),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        CompositionLocalProvider(LocalContentColor provides contentColor) {
            if (leadingIcon != null) {
                Box(
                    modifier = Modifier.size(20.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    leadingIcon()
                }
                Spacer(Modifier.width(10.dp))
            }
            Box(
                modifier = Modifier.weight(1f),
                contentAlignment = Alignment.CenterStart,
            ) {
                text()
            }
            if (trailingIcon != null) {
                Spacer(Modifier.width(8.dp))
                Box(
                    modifier = Modifier.size(20.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    trailingIcon()
                }
            }
        }
    }
}

/**
 * Reusable dropdown menu surface container using custom [Popup], [AppCardMorphRevealTransition],
 * and [AppAnchoredDropdownPositionProvider].
 */
@Composable
fun AppAnchoredDropdownMenu(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    itemCount: Int = 1,
    selectedIndex: Int = 0,
    triggerWidth: Dp = 0.dp,
    triggerHeight: Dp = 0.dp,
    anchorTopPx: Int = 0,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
    menuPadding: Dp = 4.dp,
    elevation: Dp = 3.dp,
    maxHeight: Dp = 320.dp,
    menuColor: Color? = null,
    enterDurationMillis: Int = 200,
    exitDurationMillis: Int = 180,
    onDismissFinished: (() -> Unit)? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    var surfaceMounted by remember { mutableStateOf(expanded) }
    val density = LocalDensity.current

    LaunchedEffect(expanded) {
        if (expanded) {
            surfaceMounted = true
        }
    }

    if (!surfaceMounted) return

    val triggerHeightPx = with(density) { triggerHeight.roundToPx() }
    val rowHeightPx = if (triggerHeightPx > 0) triggerHeightPx else with(density) { 40.dp.roundToPx() }
    val menuPaddingPx = with(density) { menuPadding.roundToPx() }
    val maxHeightPx = with(density) { maxHeight.roundToPx() }
    val resolvedItemCount = itemCount.coerceAtLeast(1)
    val clampedSelectedIndex = selectedIndex.coerceIn(0, resolvedItemCount - 1)
    val contentHeightPx = resolvedItemCount * rowHeightPx + menuPaddingPx * 2
    val contentTopPx = menuPaddingPx + clampedSelectedIndex * rowHeightPx

    // The selected row has to stay on the trigger card, so the viewport keeps the
    // anchor content offset and only the menu bounds are fitted to the window.
    val edgeInsetPx = with(density) { 8.dp.roundToPx() }
    val windowHeightPx = LocalWindowInfo.current.containerSize.height
    val hasWindowBounds = windowHeightPx > 0
    val topLimitPx = if (hasWindowBounds) {
        minOf(edgeInsetPx, maxOf(0, windowHeightPx - rowHeightPx))
    } else {
        0
    }
    val bottomLimitPx = if (hasWindowBounds) {
        maxOf(topLimitPx + rowHeightPx, windowHeightPx - edgeInsetPx)
    } else {
        Int.MAX_VALUE
    }

    val maxAnchorOffsetPx = maxOf(0, maxHeightPx - rowHeightPx)
    var anchorOffsetPx = contentTopPx.coerceIn(0, maxAnchorOffsetPx)
    var menuTopPx = anchorTopPx - anchorOffsetPx
    if (menuTopPx < topLimitPx) {
        menuTopPx = topLimitPx
        anchorOffsetPx = maxOf(0, anchorTopPx - menuTopPx)
    }
    val availableHeightPx = maxOf(rowHeightPx, bottomLimitPx - menuTopPx)
    val viewportHeightPx = minOf(
        maxHeightPx,
        maxOf(
            anchorOffsetPx + rowHeightPx,
            minOf(contentHeightPx, availableHeightPx),
        ),
    )
    val scrollOffsetPx = maxOf(0, contentTopPx - anchorOffsetPx)
    val viewportHeightDp = with(density) { viewportHeightPx.toDp() }

    val positionProvider = remember(menuTopPx) {
        AppAnchoredDropdownPositionProvider(
            menuTopPx = menuTopPx,
        )
    }

    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)
    val dropdownShape = RoundedCornerShape(effectiveRadius)

    val resolvedWidth = triggerWidth
    val widthModifier = if (resolvedWidth > 0.dp) {
        Modifier.width(resolvedWidth)
    } else {
        Modifier
    }

    val sourceTop = anchorOffsetPx
    val sourceRect = if (triggerWidth > 0.dp && triggerHeight > 0.dp) {
        val widthPx = with(density) { triggerWidth.toPx() }
        val heightPx = with(density) { triggerHeight.toPx() }
        Rect(0f, sourceTop.toFloat(), widthPx, (sourceTop + heightPx).toFloat())
    } else {
        Rect.Zero
    }

    Popup(
        popupPositionProvider = positionProvider,
        onDismissRequest = onDismissRequest,
        properties = PopupProperties(
            focusable = true,
            dismissOnBackPress = true,
            dismissOnClickOutside = true,
        ),
    ) {
        AppCardMorphRevealTransition(
            visible = expanded,
            sourceRect = sourceRect,
            cornerRadius = effectiveRadius,
            animateOnMount = true,
            enterDurationMillis = enterDurationMillis,
            exitDurationMillis = exitDurationMillis,
            onDismissFinished = {
                surfaceMounted = false
                onDismissFinished?.invoke()
            },
        ) {
            val morphProgress = LocalAppCardMorphProgress.current
            val surfaceColor = menuColor ?: MaterialTheme.colorScheme.surfaceContainer
            Surface(
                modifier = modifier
                    .then(widthModifier)
                    .clip(dropdownShape)
                    .clipToBounds(),
                shape = dropdownShape,
                color = surfaceColor,
                tonalElevation = elevation * morphProgress,
                shadowElevation = elevation * morphProgress,
                border = BorderStroke(
                    1.dp,
                    MaterialTheme.colorScheme.outlineVariant,
                ),
            ) {
                Column(
                    modifier = Modifier
                        .height(viewportHeightDp)
                        .verticalScroll(rememberScrollState(initial = scrollOffsetPx))
                        .padding(vertical = menuPadding),
                    content = content,
                )
            }
        }
    }
}

/**
 * Generic anchored dropdown menu component.
 *
 * - The trigger card frame grows in place: the menu keeps the trigger's left edge and width.
 * - Trigger card and menu surface share one colour, one 1dp outlineVariant border and one
 *   micro corner radius (default 3dp, capped at 4dp) kept constant throughout the morph.
 * - The original trigger card hides while the popup card covers its rectangle, so the growing
 *   card is the only visible surface and no seam appears.
 * - The selected row keeps the trigger rectangle; the menu viewport is fitted to the window so
 *   the card stays on screen without moving that row.
 * - Menu width is always exactly equal to the trigger width.
 * - Trigger height is obtained via [onSizeChanged], and rowHeight = max(40dp, triggerHeight).
 * - Selected item screen position and size match the trigger card exactly.
 * - Menu morphs from trigger card source rectangle to the final menu rectangle via [lerpAnchoredRect].
 * - Surface elevation ramps from 0dp to [elevation] across the morph instead of popping in.
 * - Other items stagger alpha based on distance from selectedIndex, closest items appearing first.
 * - Reduced motion settles immediately at final state.
 * - Dismissal retains isomorphic reverse frames back to the trigger card.
 * - Content is laid out at final size without text scaling; geometric reveal uses clip, translation, and rounded path.
 * - Dismisses on outside click or Back key press.
 * - Independent of Material3 DropdownMenu / DropdownMenuItem.
 */
@Composable
fun <T> AppAnchoredDropdown(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    items: List<T>,
    onItemSelected: (T) -> Unit,
    modifier: Modifier = Modifier,
    selectedIndex: Int = 0,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
    menuPadding: Dp = 4.dp,
    elevation: Dp = 3.dp,
    maxHeight: Dp = 320.dp,
    itemLeadingIcon: (@Composable (T) -> Unit)? = null,
    itemTrailingIcon: (@Composable (T) -> Unit)? = null,
    itemLabel: (@Composable (T) -> Unit)? = null,
    itemContent: (@Composable (item: T) -> Unit)? = null,
    trigger: @Composable () -> Unit,
) {
    var triggerWidthPx by remember { mutableIntStateOf(0) }
    var triggerHeightPx by remember { mutableIntStateOf(0) }
    var triggerTopPx by remember { mutableIntStateOf(0) }
    var popupMounted by remember { mutableStateOf(false) }
    val density = LocalDensity.current

    LaunchedEffect(expanded) {
        if (expanded) {
            popupMounted = true
        }
    }

    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)

    Box(
        modifier = modifier
            .onSizeChanged { size ->
                triggerWidthPx = size.width
                triggerHeightPx = size.height
            }
            .onGloballyPositioned { coordinates ->
                triggerTopPx = coordinates.positionInWindow().y.roundToInt()
            },
    ) {
        Box(
            modifier = Modifier.graphicsLayer {
                alpha = if (popupMounted) 0f else 1f
            },
        ) {
            trigger()
        }

        val triggerWidthDp = with(density) { triggerWidthPx.toDp() }
        val triggerHeightDp = with(density) { triggerHeightPx.toDp() }
        val rowHeightDp = maxOf(40.dp, triggerHeightDp)
        val clampedSelectedIndex = selectedIndex.coerceIn(0, maxOf(0, items.size - 1))

        AppAnchoredDropdownMenu(
            expanded = expanded,
            onDismissRequest = onDismissRequest,
            itemCount = items.size,
            selectedIndex = clampedSelectedIndex,
            triggerWidth = triggerWidthDp,
            triggerHeight = triggerHeightDp,
            anchorTopPx = triggerTopPx,
            cornerRadius = effectiveRadius,
            menuPadding = menuPadding,
            elevation = elevation,
            maxHeight = maxHeight,
            onDismissFinished = { popupMounted = false },
        ) {
            items.forEachIndexed { index, item ->
                AppStaggeredFadeReveal(
                    index = index,
                    selectedIndex = clampedSelectedIndex,
                    totalItems = items.size,
                ) {
                    Box(modifier = Modifier.height(rowHeightDp)) {
                        if (itemContent != null) {
                            itemContent(item)
                        } else {
                            AppAnchoredDropdownItem(
                                text = {
                                    if (itemLabel != null) {
                                        itemLabel(item)
                                    } else {
                                        Text(
                                            text = item.toString(),
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis,
                                            style = MaterialTheme.typography.bodyMedium,
                                        )
                                    }
                                },
                                leadingIcon = itemLeadingIcon?.let { icon -> { icon(item) } },
                                trailingIcon = itemTrailingIcon?.let { icon -> { icon(item) } },
                                onClick = {
                                    onItemSelected(item)
                                    onDismissRequest()
                                },
                            )
                        }
                    }
                }
            }
        }
    }
}

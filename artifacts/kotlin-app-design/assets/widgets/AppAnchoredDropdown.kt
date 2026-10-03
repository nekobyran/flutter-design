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
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.layout.layout
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import kotlin.math.roundToInt

val DefaultAppDropdownCornerRadius: Dp = 3.dp
val MaxAppDropdownCornerRadius: Dp = 4.dp
val DefaultAppDropdownVerticalOffset: Dp = 4.dp

/**
 * Reusable transition that animates opacity (fade) and vertical expansion/collapse.
 *
 * On entry, the content expands downward from its top anchor and fades in.
 * On exit, the content fades out and collapses upward towards its top anchor.
 * Under reduced motion settings, animations are bypassed and settle immediately.
 *
 * @param animateOnMount Starts an initially visible transition from collapsed state.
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
 * Custom [PopupPositionProvider] that aligns the menu's left edge in-place with the trigger's left edge
 * and places the menu's top edge approximately 4dp below the trigger's bottom edge.
 */
class AppAnchoredDropdownPositionProvider(
    private val verticalOffsetPx: Int,
    private val edgeMarginPx: Int = 8,
) : PopupPositionProvider {
    override fun calculatePosition(
        anchorBounds: IntRect,
        windowSize: IntSize,
        layoutDirection: LayoutDirection,
        popupContentSize: IntSize,
    ): IntOffset {
        // 原位对齐左边缘: Align left edge of menu with left edge of trigger
        val rawX = anchorBounds.left
        val maxX = (windowSize.width - popupContentSize.width - edgeMarginPx).coerceAtLeast(edgeMarginPx)
        val x = rawX.coerceIn(edgeMarginPx, maxX)

        // 顶边贴触发器下方约 4dp
        val belowY = anchorBounds.bottom + verticalOffsetPx
        val maxY = (windowSize.height - popupContentSize.height - edgeMarginPx).coerceAtLeast(edgeMarginPx)
        val y = if (belowY <= maxY) {
            belowY
        } else {
            val aboveY = anchorBounds.top - verticalOffsetPx - popupContentSize.height
            if (aboveY >= edgeMarginPx) aboveY else belowY.coerceIn(edgeMarginPx, maxY)
        }

        return IntOffset(x, y)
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
) {
    val contentColor = if (enabled) {
        MaterialTheme.colorScheme.onSurface
    } else {
        MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f)
    }

    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = 40.dp)
            .clickable(enabled = enabled, onClick = onClick)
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
 * Reusable dropdown menu surface container using custom [Popup] and [AppAnchoredDropdownPositionProvider].
 */
@Composable
fun AppAnchoredDropdownMenu(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    modifier: Modifier = Modifier,
    minWidth: Dp = 0.dp,
    triggerWidth: Dp = 0.dp,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
    verticalOffset: Dp = DefaultAppDropdownVerticalOffset,
    elevation: Dp = 3.dp,
    maxHeight: Dp = 280.dp,
    content: @Composable ColumnScope.() -> Unit,
) {
    var popupMounted by remember { mutableStateOf(expanded) }
    val density = LocalDensity.current

    LaunchedEffect(expanded) {
        if (expanded) {
            popupMounted = true
        }
    }

    if (!popupMounted) return

    val verticalOffsetPx = with(density) { verticalOffset.roundToPx() }
    val edgeMarginPx = with(density) { 8.dp.roundToPx() }
    val positionProvider = remember(verticalOffsetPx, edgeMarginPx) {
        AppAnchoredDropdownPositionProvider(
            verticalOffsetPx = verticalOffsetPx,
            edgeMarginPx = edgeMarginPx,
        )
    }

    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)
    val dropdownShape = RoundedCornerShape(effectiveRadius)

    val resolvedWidth = if (triggerWidth > 0.dp) {
        maxOf(triggerWidth, minWidth)
    } else {
        minWidth
    }

    val widthModifier = if (resolvedWidth > 0.dp) {
        Modifier.width(resolvedWidth)
    } else {
        Modifier.widthIn(min = minWidth)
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
        AppFadeExpandTransition(
            visible = expanded,
            animateOnMount = true,
            onDismissFinished = { popupMounted = false },
        ) {
            Surface(
                modifier = modifier
                    .then(widthModifier)
                    .clip(dropdownShape)
                    .clipToBounds(),
                shape = dropdownShape,
                color = MaterialTheme.colorScheme.surfaceContainerHigh,
                tonalElevation = elevation,
                shadowElevation = elevation,
                border = BorderStroke(
                    1.dp,
                    MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f),
                ),
            ) {
                Column(
                    modifier = Modifier
                        .heightIn(max = maxHeight)
                        .verticalScroll(rememberScrollState())
                        .padding(vertical = 4.dp),
                    content = content,
                )
            }
        }
    }
}

/**
 * Generic anchored dropdown menu component.
 *
 * - Left edge of menu aligns in-place with trigger left edge.
 * - Top edge sits ~4dp below trigger bottom edge.
 * - Menu width defaults to matching trigger width while respecting [minWidth].
 * - Dismisses on outside click or Back key press.
 * - Plays fade-out + upward collapse animation on close, terminating immediately when reduced motion is requested.
 * - Subtle corner radius defaults to 3dp and is strictly capped at 4dp.
 * - Independent of Material3 DropdownMenu / DropdownMenuItem.
 */
@Composable
fun <T> AppAnchoredDropdown(
    expanded: Boolean,
    onDismissRequest: () -> Unit,
    items: List<T>,
    onItemSelected: (T) -> Unit,
    modifier: Modifier = Modifier,
    minWidth: Dp = 0.dp,
    cornerRadius: Dp = DefaultAppDropdownCornerRadius,
    verticalOffset: Dp = DefaultAppDropdownVerticalOffset,
    elevation: Dp = 3.dp,
    maxHeight: Dp = 280.dp,
    itemLeadingIcon: (@Composable (T) -> Unit)? = null,
    itemTrailingIcon: (@Composable (T) -> Unit)? = null,
    itemLabel: (@Composable (T) -> Unit)? = null,
    itemContent: (@Composable (item: T) -> Unit)? = null,
    trigger: @Composable () -> Unit,
) {
    var triggerWidthDp by remember { mutableStateOf(0.dp) }
    var popupMounted by remember { mutableStateOf(expanded) }
    val density = LocalDensity.current

    LaunchedEffect(expanded) {
        if (expanded) {
            popupMounted = true
        }
    }

    val effectiveRadius = cornerRadius.coerceIn(0.dp, MaxAppDropdownCornerRadius)
    val dropdownShape = RoundedCornerShape(effectiveRadius)

    Box(
        modifier = modifier.onSizeChanged { size ->
            triggerWidthDp = with(density) { size.width.toDp() }
        },
    ) {
        trigger()

        if (popupMounted) {
            val verticalOffsetPx = with(density) { verticalOffset.roundToPx() }
            val edgeMarginPx = with(density) { 8.dp.roundToPx() }
            val positionProvider = remember(verticalOffsetPx, edgeMarginPx) {
                AppAnchoredDropdownPositionProvider(
                    verticalOffsetPx = verticalOffsetPx,
                    edgeMarginPx = edgeMarginPx,
                )
            }

            val resolvedWidth = if (triggerWidthDp > 0.dp) {
                maxOf(triggerWidthDp, minWidth)
            } else {
                minWidth
            }

            val widthModifier = if (resolvedWidth > 0.dp) {
                Modifier.width(resolvedWidth)
            } else {
                Modifier.widthIn(min = minWidth)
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
                AppFadeExpandTransition(
                    visible = expanded,
                    animateOnMount = true,
                    onDismissFinished = { popupMounted = false },
                ) {
                    Surface(
                        modifier = widthModifier
                            .clip(dropdownShape)
                            .clipToBounds(),
                        shape = dropdownShape,
                        color = MaterialTheme.colorScheme.surfaceContainerHigh,
                        tonalElevation = elevation,
                        shadowElevation = elevation,
                        border = BorderStroke(
                            1.dp,
                            MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f),
                        ),
                    ) {
                        Column(
                            modifier = Modifier
                                .heightIn(max = maxHeight)
                                .verticalScroll(rememberScrollState())
                                .padding(vertical = 4.dp),
                        ) {
                            items.forEach { item ->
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
    }
}

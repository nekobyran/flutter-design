@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)

package com.example.kotlindesign.widgets


import android.content.res.Configuration
import androidx.compose.animation.AnimatedContent

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.detectDragGesturesAfterLongPress
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.navigationBarsPadding

import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredHeight
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.PointerType
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf

import androidx.compose.runtime.key
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveableStateHolder

import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.ui.graphics.TransformOrigin

import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import androidx.compose.ui.window.PopupProperties
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt



const val APP_ADAPTIVE_BREAKPOINT_DP = 840
const val APP_NAV_SIDEBAR_COMPACT_WIDTH_DP = 196
const val APP_NAV_SIDEBAR_EXPANDED_WIDTH_DP = 224
const val APP_NAV_SIDEBAR_RADIUS_DP = 10
const val APP_NAV_ITEM_HEIGHT_DP = 36
const val APP_NAV_ICON_DP = 18
const val APP_NAV_ITEM_RADIUS_DP = 10
const val APP_NAV_HEADER_ICON_DP = 22
const val APP_NAV_QUICK_ACTION_ICON_DP = 18
const val APP_NAV_BOTTOM_HEIGHT_DP = 72

const val APP_MASTER_DETAIL_LARGE_BREAKPOINT_DP = 1200
const val APP_MASTER_DETAIL_EXPANDED_WIDTH_DP = 360
const val APP_MASTER_DETAIL_LARGE_WIDTH_DP = 412

data class AppDestination(
    val label: String,
    val icon: ImageVector,
    val selectedIcon: ImageVector = icon,
)

object AppMaterialSurfaceTokens {
    fun acrylicOverlay(color: Color): Color = color.copy(alpha = 0.58f)

    fun micaSurface(color: Color): Color = color.copy(alpha = 0.82f)

    fun elevatedSurface(color: Color): Color = color
}

@Composable
fun AppNavigationPageStack(
    selectedIndex: Int,
    pages: List<@Composable () -> Unit>,
    vertical: Boolean,
    modifier: Modifier = Modifier,
) {
    require(pages.isNotEmpty()) { "pages must not be empty" }
    require(selectedIndex in pages.indices) { "selectedIndex must be in pages.indices" }

    val reduced = flutterDesignReducedMotion()
            val stateHolder = rememberSaveableStateHolder()
    val travelPx = with(LocalDensity.current) {
        FlutterDesignMotion.NavigationContentTravelDp.dp.roundToPx()
    }
    AnimatedContent(
        targetState = selectedIndex,
        modifier = modifier.fillMaxSize(),
        transitionSpec = {
            if (reduced) {
                EnterTransition.None togetherWith ExitTransition.None
                        } else {
                val forward = targetState > initialState
                val enterSlide = if (vertical) {
                    slideInVertically(
                        animationSpec = tween(
                            durationMillis = FlutterDesignMotion.NavigationContentMillis,
                            easing = FlutterDesignMotion.NavigationContentEasing,
                        ),
                        initialOffsetY = { if (forward) travelPx else -travelPx },
                    )
                } else {
                    slideInHorizontally(
                        animationSpec = tween(
                            durationMillis = FlutterDesignMotion.NavigationContentMillis,
                            easing = FlutterDesignMotion.NavigationContentEasing,
                        ),
                        initialOffsetX = { if (forward) travelPx else -travelPx },
                    )
                }
                val exitSlide = if (vertical) {
                    slideOutVertically(
                        animationSpec = tween(
                            durationMillis = FlutterDesignMotion.NavigationContentMillis,
                            easing = FlutterDesignMotion.NavigationContentEasing,
                        ),
                        targetOffsetY = { if (forward) -travelPx else travelPx },
                    )
                } else {
                    slideOutHorizontally(
                        animationSpec = tween(
                            durationMillis = FlutterDesignMotion.NavigationContentMillis,
                            easing = FlutterDesignMotion.NavigationContentEasing,
                        ),
                        targetOffsetX = { if (forward) -travelPx else travelPx },
                    )
                }
                val fadeSpec = tween<Float>(
                    durationMillis = FlutterDesignMotion.NavigationContentMillis,
                    easing = FlutterDesignMotion.NavigationContentEasing,
                )
                (enterSlide + fadeIn(animationSpec = fadeSpec)) togetherWith
                    (exitSlide + fadeOut(animationSpec = fadeSpec))
            }
        },
                label = "app-navigation-page-crossfade",
    ) { pageIndex ->
        stateHolder.SaveableStateProvider(pageIndex) {
            pages[pageIndex]()
        }
    }
}

@Composable
fun AppAdaptiveNavigationBar(
    destinations: List<AppDestination>,
    selectedIndex: Int,
    onDestinationSelected: (Int) -> Unit,
    pages: List<@Composable () -> Unit>,
    modifier: Modifier = Modifier,
    appTitle: String = "Luma UI Lab",
    appIcon: ImageVector? = null,
    quickActionLabel: String? = null,
    quickActionIcon: ImageVector = Icons.Outlined.Search,
    onQuickAction: (() -> Unit)? = null,
) {
        require(pages.size == destinations.size) {
        "pages must match destinations size"
    }
    val vertical =
        LocalConfiguration.current.orientation == Configuration.ORIENTATION_LANDSCAPE
    AppAdaptiveNavigationBar(
        destinations = destinations,
        selectedIndex = selectedIndex,
        onDestinationSelected = onDestinationSelected,
        modifier = modifier,
        appTitle = appTitle,
        appIcon = appIcon,
        quickActionLabel = quickActionLabel,
        quickActionIcon = quickActionIcon,
        onQuickAction = onQuickAction,
        child = {
            AppNavigationPageStack(
                                selectedIndex = selectedIndex,
                pages = pages,
                vertical = vertical,
            )
        },
    )
}

@Composable
fun AppAdaptiveNavigationBar(
    destinations: List<AppDestination>,
    selectedIndex: Int,
    onDestinationSelected: (Int) -> Unit,
    modifier: Modifier = Modifier,
    appTitle: String = "Luma UI Lab",
    appIcon: ImageVector? = null,
    quickActionLabel: String? = null,
    quickActionIcon: ImageVector = Icons.Outlined.Search,
    onQuickAction: (() -> Unit)? = null,
    child: @Composable () -> Unit,
) {
    BoxWithConstraints(modifier.fillMaxSize()) {
                val landscape = LocalConfiguration.current.orientation == Configuration.ORIENTATION_LANDSCAPE
        val reduced = flutterDesignReducedMotion()
        val previousIndex = remember { intArrayOf(selectedIndex) }
        val indicatorReverse = selectedIndex < previousIndex[0]
        previousIndex[0] = selectedIndex
        val indicatorMillis = if (reduced) {
            0
        } else if (indicatorReverse) {
            FlutterDesignMotion.NavigationIndicatorReverseMillis
        } else {
            FlutterDesignMotion.NavigationIndicatorMillis
        }
        val indicatorEasing = if (indicatorReverse) {
            FlutterDesignMotion.NavigationIndicatorReverseEasing
        } else {
            FlutterDesignMotion.NavigationIndicatorEasing
        }


        val sidebarWidth = if (maxWidth >= APP_MASTER_DETAIL_LARGE_BREAKPOINT_DP.dp) APP_NAV_SIDEBAR_EXPANDED_WIDTH_DP.dp else APP_NAV_SIDEBAR_COMPACT_WIDTH_DP.dp
        val handoverMillis = if (reduced) {
            0
        } else if (landscape) {
            FlutterDesignMotion.SidebarOpenMillis
        } else {
            FlutterDesignMotion.SidebarCloseMillis
        }
        val handoverEasing = if (landscape) {
            FlutterDesignMotion.EaseOutCubic
        } else {
            FlutterDesignMotion.EaseInCubic
        }
        // One shell serves both phone presentations. The bar keeps its own layout while
        // it swings up around the shared bottom-left corner, the rail wipes open on the
        // same value, and the reserved bottom band shrinks with it, so rotating a phone
        // re-uses the mounted page tree instead of swapping between two of them.
        val handover by animateFloatAsState(
            targetValue = if (landscape) 1f else 0f,
            animationSpec = tween(
                durationMillis = handoverMillis,
                easing = handoverEasing,
            ),
            label = "app-navigation-mobile-handover",
        )
        val presence = (1f - handover).coerceIn(0f, 1f)
        val barBottomInset = WindowInsets.navigationBars.asPaddingValues().calculateBottomPadding()

        Box(Modifier.fillMaxSize()) {
            Row(
                Modifier
                    .fillMaxSize()
                    .padding(bottom = (APP_NAV_BOTTOM_HEIGHT_DP.dp + barBottomInset) * presence),
            ) {
                if (handover > 0f) {
                    Box(
                        Modifier
                            .width(sidebarWidth * handover)
                            .fillMaxHeight()
                            .clipToBounds(),
                    ) {
                        Surface(
                            modifier = Modifier.requiredWidth(sidebarWidth).fillMaxHeight(),
                    color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
                    shape = RoundedCornerShape(topEnd = APP_NAV_SIDEBAR_RADIUS_DP.dp, bottomEnd = APP_NAV_SIDEBAR_RADIUS_DP.dp),
                ) {
                    Column(
                        Modifier
                            .fillMaxSize()
                            .safeDrawingPadding()
                            .padding(horizontal = 10.dp, vertical = 10.dp),
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Icon(
                                appIcon ?: destinations.firstOrNull()?.selectedIcon ?: quickActionIcon,
                                contentDescription = null,
                                tint = MaterialTheme.colorScheme.primary,
                                modifier = Modifier.size(APP_NAV_HEADER_ICON_DP.dp),
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(
                                appTitle,
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold,
                                maxLines = 1,
                            )
                        }

                        if (quickActionLabel != null && onQuickAction != null) {
                            Spacer(Modifier.height(8.dp))
                            FilledTonalButton(
                                onClick = onQuickAction,
                                modifier = Modifier.fillMaxWidth(),
                                shape = RoundedCornerShape(999.dp),
                                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 7.dp),
                            ) {
                                Icon(quickActionIcon, contentDescription = null, modifier = Modifier.size(APP_NAV_QUICK_ACTION_ICON_DP.dp))
                                Spacer(Modifier.width(8.dp))
                                Text(quickActionLabel, maxLines = 1, fontWeight = FontWeight.SemiBold)
                            }
                        }

                        Spacer(Modifier.height(8.dp))
                        Box(Modifier.fillMaxWidth().weight(1f)) {
                            val indicatorOffset by animateDpAsState(
                                targetValue = (APP_NAV_ITEM_HEIGHT_DP * selectedIndex).dp,
                                animationSpec = tween(
                                    durationMillis = indicatorMillis,
                                                                        easing = indicatorEasing,

                                ),
                                label = "app-navigation-indicator-y",
                            )
                            Box(
                                Modifier
                                    .fillMaxWidth()
                                    .height(APP_NAV_ITEM_HEIGHT_DP.dp)
                                    .offset(y = indicatorOffset)
                                    .padding(vertical = 2.dp)
                                    .background(
                                        MaterialTheme.colorScheme.secondaryContainer,
                                        RoundedCornerShape(APP_NAV_ITEM_RADIUS_DP.dp),
                                    ),
                            )
                            Column {
                                destinations.forEachIndexed { index, destination ->
                                    val selected = index == selectedIndex
                                    Row(
                                        Modifier
                                            .fillMaxWidth()
                                            .height(APP_NAV_ITEM_HEIGHT_DP.dp)
                                            .clip(RoundedCornerShape(APP_NAV_ITEM_RADIUS_DP.dp))
                                            .semantics {
                                                contentDescription = destination.label
                                                stateDescription = if (selected) "selected" else "not selected"
                                            }
                                            .clickable { onDestinationSelected(index) }
                                            .padding(horizontal = 10.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                    ) {
                                        Icon(
                                            if (selected) destination.selectedIcon else destination.icon,
                                            contentDescription = null,
                                            tint = if (selected) {
                                                MaterialTheme.colorScheme.onSecondaryContainer
                                            } else {
                                                MaterialTheme.colorScheme.onSurfaceVariant
                                            },
                                            modifier = Modifier.size(APP_NAV_ICON_DP.dp),
                                        )
                                        Spacer(Modifier.width(10.dp))
                                        Text(
                                            destination.label,
                                            style = MaterialTheme.typography.labelLarge,
                                            fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                                            color = if (selected) {
                                                MaterialTheme.colorScheme.onSecondaryContainer
                                            } else {
                                                MaterialTheme.colorScheme.onSurfaceVariant
                                            },
                                            maxLines = 1,
                                        )
                                    }
                                }
                            }
                        }
                    }
                        }
                    }
                }
                Box(Modifier.weight(1f).fillMaxHeight()) { child() }
            }

            if (handover < 1f) {
                Surface(
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .fillMaxWidth()
                        .graphicsLayer {
                            rotationZ = -90f * handover
                            transformOrigin = TransformOrigin(0f, 1f)
                            alpha = presence
                        },
                    color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
                ) {
                    BoxWithConstraints(
                        Modifier
                            .fillMaxWidth()
                            .height(APP_NAV_BOTTOM_HEIGHT_DP.dp)
                            .navigationBarsPadding(),
                        ) {
                            val itemWidth = maxWidth / destinations.size.toFloat()
                            val indicatorOffset by animateDpAsState(
                                targetValue = itemWidth * selectedIndex.toFloat(),
                                animationSpec = tween(
                                    durationMillis = indicatorMillis,
                                                                        easing = indicatorEasing,

                                ),
                                label = "app-navigation-indicator-x",
                            )
                            Box(
                                Modifier
                                    .offset(x = indicatorOffset + 8.dp, y = 8.dp)
                                    .width(itemWidth - 16.dp)
                                    .height(40.dp)
                                    .background(
                                        MaterialTheme.colorScheme.secondaryContainer,
                                        RoundedCornerShape(20.dp),
                                    ),
                            )
                            Row(Modifier.fillMaxWidth()) {
                                destinations.forEachIndexed { index, destination ->
                                    val selected = index == selectedIndex
                                    Column(
                                        Modifier
                                            .weight(1f)
                                            .height(56.dp)
                                            .semantics {
                                                contentDescription = destination.label
                                                stateDescription = if (selected) "selected" else "not selected"
                                            }
                                            .clickable { onDestinationSelected(index) },
                                        horizontalAlignment = Alignment.CenterHorizontally,
                                        verticalArrangement = Arrangement.Center,
                                    ) {
                                        Icon(
                                            if (selected) destination.selectedIcon else destination.icon,
                                            contentDescription = null,
                                            tint = if (selected) {
                                                MaterialTheme.colorScheme.onSecondaryContainer
                                            } else {
                                                MaterialTheme.colorScheme.onSurfaceVariant
                                            },
                                            modifier = Modifier.size(APP_NAV_ICON_DP.dp),
                                        )
                                        Spacer(Modifier.height(3.dp))
                                        Text(
                                            destination.label,
                                            style = MaterialTheme.typography.labelSmall,
                                            fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                                            color = if (selected) {
                                                MaterialTheme.colorScheme.onSecondaryContainer
                                            } else {
                                                MaterialTheme.colorScheme.onSurfaceVariant
                                            },
                                            maxLines = 1,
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

@Composable
fun AppAdaptiveMasterDetailLayout(
    master: @Composable () -> Unit,
    detail: @Composable () -> Unit,
    modifier: Modifier = Modifier,
        masterWidth: Dp? = null,
    gap: Dp = 0.dp,
    detailRadius: Dp = 0.dp,
    outerPadding: PaddingValues = PaddingValues(0.dp),
    masterColor: Color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
    detailColor: Color = AppMaterialSurfaceTokens.micaSurface(MaterialTheme.colorScheme.surface),

) {
    BoxWithConstraints(modifier.fillMaxSize()) {
        val resolvedMaster = masterWidth ?: if (maxWidth >= APP_MASTER_DETAIL_LARGE_BREAKPOINT_DP.dp) {
            APP_MASTER_DETAIL_LARGE_WIDTH_DP.dp
        } else {
            APP_MASTER_DETAIL_EXPANDED_WIDTH_DP.dp
        }
        Row(
            Modifier
                .fillMaxSize()
                .padding(outerPadding),
        ) {
            Surface(
                modifier = Modifier.width(resolvedMaster).fillMaxHeight(),
                color = masterColor,
            ) { master() }
            Spacer(Modifier.width(gap))
            Surface(
                modifier = Modifier.weight(1f).fillMaxHeight(),
                color = detailColor,
                shape = RoundedCornerShape(detailRadius),
            ) { detail() }
        }
    }
}

@Composable
fun AppSidebarMasterDetailLayout(
    sidebar: @Composable () -> Unit,
    detail: @Composable () -> Unit,
    compactSidebarOpen: Boolean,
    onCompactSidebarChanged: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
    sidebarWidth: Dp = 320.dp,
    wideSidebarExpanded: Boolean = true,
) {
    val reduced = flutterDesignReducedMotion()
    BoxWithConstraints(modifier.fillMaxSize()) {
        val density = LocalDensity.current
        if (maxWidth >= APP_ADAPTIVE_BREAKPOINT_DP.dp) {
            val duration = if (reduced) {
                0
            } else if (wideSidebarExpanded) {
                FlutterDesignMotion.SidebarOpenMillis
            } else {
                FlutterDesignMotion.SidebarCloseMillis
            }
            val progress by animateFloatAsState(
                targetValue = if (wideSidebarExpanded) 1f else 0f,
                animationSpec = tween(
                    durationMillis = duration,
                    easing = if (wideSidebarExpanded) {
                        FlutterDesignMotion.EaseOutCubic
                    } else {
                        FlutterDesignMotion.EaseInCubic
                    },
                ),
                label = "app-sidebar-master-detail-wide",
            )
            val widthPx = with(density) { sidebarWidth.toPx() }
            Box(Modifier.fillMaxSize().clipToBounds()) {
                Surface(
                    modifier = Modifier
                        .width(sidebarWidth)
                        .fillMaxHeight()
                        .graphicsLayer {
                            translationX = -widthPx * FlutterDesignMotion.SidebarParallaxFactor * (1f - progress)
                        }
                        .then(
                            if (progress < 0.98f) {
                                Modifier.pointerInput(progress) {
                                    awaitPointerEventScope {
                                        while (true) {
                                            val event = awaitPointerEvent()
                                            event.changes.forEach { it.consume() }
                                        }
                                    }
                                }
                            } else {
                                Modifier
                            },
                        ),
                    color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
                ) { sidebar() }
                Surface(
                    modifier = Modifier
                        .fillMaxSize()
                        .graphicsLayer { translationX = widthPx * progress },
                    color = MaterialTheme.colorScheme.surface,
                ) { detail() }
            }
        } else {
            val resolvedWidth = sidebarWidth.coerceIn(240.dp, maxWidth * 0.88f)
            val duration = if (reduced) 0 else FlutterDesignMotion.SidebarMasterDetailMillis
            val scrimProgress by animateFloatAsState(
                targetValue = if (compactSidebarOpen) 1f else 0f,
                animationSpec = tween(durationMillis = duration, easing = LinearEasing),
                label = "app-sidebar-master-detail-scrim",
            )
            val sidebarProgress by animateFloatAsState(
                targetValue = if (compactSidebarOpen) 1f else 0f,
                animationSpec = tween(durationMillis = duration, easing = FlutterDesignMotion.EaseOutCubic),
                label = "app-sidebar-master-detail-position",
            )
            val widthPx = with(density) { resolvedWidth.toPx() }
            Box(Modifier.fillMaxSize()) {
                Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.surface) { detail() }
                Box(
                    Modifier
                        .fillMaxSize()
                        .graphicsLayer { alpha = scrimProgress }
                        .background(MaterialTheme.colorScheme.scrim.copy(alpha = 0.32f))
                        .then(
                            if (compactSidebarOpen) {
                                Modifier.clickable { onCompactSidebarChanged(false) }
                            } else {
                                Modifier
                            },
                        ),
                )
                Surface(
                    modifier = Modifier
                        .width(resolvedWidth)
                        .fillMaxHeight()
                        .graphicsLayer {
                            translationX = -widthPx * (1f - sidebarProgress)
                        },
                    color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
                    shadowElevation = if (compactSidebarOpen) 8.dp else 0.dp,
                ) { sidebar() }
            }
        }
    }
}


@Composable
fun AppSidebarLayout(
    expanded: Boolean,
    header: @Composable () -> Unit,
    sidebar: @Composable () -> Unit,
    child: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    headerHeight: Dp = 64.dp,
    sidebarWidth: Dp? = null,
    contentColor: Color = MaterialTheme.colorScheme.surface,
    sidebarColor: Color = AppMaterialSurfaceTokens.acrylicOverlay(MaterialTheme.colorScheme.surfaceContainerLow),
) {
    val reduced = flutterDesignReducedMotion()
    val controller = remember { Animatable(if (expanded) 1f else 0f) }
    var opening by remember { mutableStateOf(expanded) }
    LaunchedEffect(expanded, reduced) {
        val target = if (expanded) 1f else 0f
        if (reduced) {
            opening = expanded
            controller.snapTo(target)
        } else {
            opening = expanded
            val baseMillis = if (expanded) {
                FlutterDesignMotion.SidebarOpenMillis
            } else {
                FlutterDesignMotion.SidebarCloseMillis
            }
            val remainingFraction = kotlin.math.abs(target - controller.value)
            controller.animateTo(
                targetValue = target,
                animationSpec = tween(
                    durationMillis = (baseMillis * remainingFraction).roundToInt().coerceAtLeast(1),
                    easing = LinearEasing,
                ),
            )
        }
    }
    val progress = if (opening) {
        FlutterDesignMotion.EaseOutCubic.transform(controller.value)
    } else {
        FlutterDesignMotion.EaseInCubic.transform(controller.value)
    }
    val density = LocalDensity.current
    
    Column(modifier.fillMaxSize()) {
        Surface(
            modifier = Modifier.fillMaxWidth().height(headerHeight),
            color = contentColor,
        ) { header() }
        BoxWithConstraints(Modifier.weight(1f).fillMaxWidth()) {
            val resolvedWidth = sidebarWidth ?: (maxWidth.value * FlutterDesignMotion.SidebarViewportFraction)
                .coerceIn(FlutterDesignMotion.SidebarMinWidthDp, FlutterDesignMotion.SidebarMaxWidthDp)
                .dp
            val widthPx = with(density) { resolvedWidth.toPx() }
            Box(Modifier.fillMaxSize().clipToBounds()) {
                Box(
                    modifier = Modifier
                        .width(resolvedWidth)
                        .fillMaxHeight()
                        .graphicsLayer {
                            translationX = -widthPx * FlutterDesignMotion.SidebarParallaxFactor * (1f - progress)
                        }
                        .then(
                            if (progress < 0.98f) {
                                Modifier.pointerInput(progress) {
                                    awaitPointerEventScope {
                                        while (true) {
                                            val event = awaitPointerEvent()
                                            event.changes.forEach { it.consume() }
                                        }
                                    }
                                }
                            } else {
                                Modifier
                            },
                        ),
                ) {
                    Canvas(Modifier.fillMaxSize()) {
                        drawRect(sidebarColor)
                    }
                    Box(Modifier.fillMaxSize()) { sidebar() }
                }
                Surface(
                    modifier = Modifier
                        .fillMaxSize()
                        .graphicsLayer { translationX = widthPx * progress },
                    color = contentColor,
                ) { child() }
            }
        }
    }
}

/** Exact Kotlin equivalent of FlutterDesign AppCustomPaintedSignalControl. */
@Composable
fun AppCustomPaintedSignalControl(
    progress: Float,
    label: String,
    valueLabel: String,
    modifier: Modifier = Modifier,
) {
    val colors = MaterialTheme.colorScheme
    val clampedProgress = progress.coerceIn(0f, 1f)
    Box(
        modifier = modifier
            .size(width = 176.dp, height = 112.dp)
            .semantics {
                contentDescription = label
                stateDescription = valueLabel
            },
        contentAlignment = Alignment.Center,
    ) {
        Canvas(Modifier.fillMaxSize()) {
            val inset = 1.dp.toPx()
            val corner = 28.dp.toPx()
            val rectSize = Size(size.width - inset * 2f, size.height - inset * 2f)
            drawRoundRect(
                brush = Brush.linearGradient(
                    colors = listOf(colors.surfaceContainerHigh, colors.surfaceContainerLow),
                ),
                topLeft = Offset(inset, inset),
                size = rectSize,
                cornerRadius = CornerRadius(corner, corner),
            )
            drawRoundRect(
                color = colors.outlineVariant.copy(alpha = 0.70f),
                topLeft = Offset(inset, inset),
                size = rectSize,
                cornerRadius = CornerRadius(corner, corner),
                style = Stroke(width = 1.dp.toPx()),
            )

            val center = Offset(size.width / 2f, size.height / 2f + 2.dp.toPx())
            val radius = 42.dp.toPx()
            val arcSize = Size(radius * 2f, radius * 2f)
            val arcTopLeft = Offset(center.x - radius, center.y - radius)
            val startDegrees = (0.78 * 180.0).toFloat()
            val sweepDegrees = (1.44 * 180.0).toFloat()
            drawArc(
                color = colors.onSurface.copy(alpha = 0.12f),
                startAngle = startDegrees,
                sweepAngle = sweepDegrees,
                useCenter = false,
                topLeft = arcTopLeft,
                size = arcSize,
                style = Stroke(width = 9.dp.toPx(), cap = StrokeCap.Round),
            )
            drawArc(
                color = colors.primary,
                startAngle = startDegrees,
                sweepAngle = sweepDegrees * clampedProgress,
                useCenter = false,
                topLeft = arcTopLeft,
                size = arcSize,
                style = Stroke(width = 9.dp.toPx(), cap = StrokeCap.Round),
            )

            val startRadians = PI * 0.78
            val sweepRadians = PI * 1.44
            for (index in 0..6) {
                val angle = startRadians + sweepRadians * index / 6.0
                val outerRadius = 52.dp.toPx()
                val innerRadius = 47.dp.toPx()
                val outer = Offset(
                    center.x + cos(angle).toFloat() * outerRadius,
                    center.y + sin(angle).toFloat() * outerRadius,
                )
                val inner = Offset(
                    center.x + cos(angle).toFloat() * innerRadius,
                    center.y + sin(angle).toFloat() * innerRadius,
                )
                drawLine(
                    color = colors.onSurfaceVariant.copy(alpha = 0.55f),
                    start = inner,
                    end = outer,
                    strokeWidth = 1.5.dp.toPx(),
                    cap = StrokeCap.Round,
                )
            }

            val knobAngle = startRadians + sweepRadians * clampedProgress
            val knobCenter = Offset(
                center.x + cos(knobAngle).toFloat() * radius,
                center.y + sin(knobAngle).toFloat() * radius,
            )
            drawCircle(
                color = colors.primaryContainer,
                radius = 5.5.dp.toPx(),
                center = knobCenter,
            )
            drawCircle(
                color = colors.onPrimaryContainer,
                radius = 3.2.dp.toPx(),
                center = knobCenter,
            )
        }
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                text = "${(clampedProgress * 100f).roundToInt()}%",
                                style = MaterialTheme.typography.headlineSmall.copy(fontWeight = FontWeight.W700),
                color = colors.onSurface,
            )
            Spacer(Modifier.height(4.dp))
            Text(
                text = label,
                style = MaterialTheme.typography.labelMedium,
                color = colors.onSurfaceVariant,
            )
        }
    }
}

@Composable
fun AppCategoryBar(
    labels: List<String>,
    selectedIndex: Int,
    onSelected: (Int) -> Unit,
    modifier: Modifier = Modifier,
    actions: @Composable RowScope.() -> Unit = {},
) {
    require(labels.isNotEmpty())
    require(selectedIndex in labels.indices)
    val reduced = flutterDesignReducedMotion()
    val density = LocalDensity.current
    val textMeasurer = rememberTextMeasurer()
    val labelStyle = MaterialTheme.typography.labelLarge.copy(fontWeight = FontWeight.W500)
    val labelWidths = remember(labels, labelStyle, density.fontScale) {
        labels.map { label ->
            with(density) {
                textMeasurer.measure(
                    text = AnnotatedString(label),
                    style = labelStyle,
                    maxLines = 1,
                ).size.width.toDp()
            }
        }
    }
    val labelWidthsPx = remember(labelWidths, density) {
        labelWidths.map { width -> with(density) { width.toPx() } }
    }
    val labelGapPx = with(density) { 24.dp.toPx() }
    val horizontalPaddingPx = with(density) { 20.dp.toPx() }
    val centersPx = remember(labelWidthsPx, labelGapPx, horizontalPaddingPx) {
        var cursor = horizontalPaddingPx
        labelWidthsPx.map { width ->
            // Each label box is labelWidth + 24dp wide with the text centred,
            // so its visual centre sits half a gap to the right of the slot edge.
            val center = cursor + labelGapPx / 2f + width / 2f
            cursor += width + labelGapPx
            center
        }
    }
    val indicatorWidthsPx = labelWidthsPx
    val currentSelectedIndex by rememberUpdatedState(selectedIndex)
    val currentOnSelected by rememberUpdatedState(onSelected)
    val targetCenterPx = centersPx[selectedIndex]
    val targetWidthPx = indicatorWidthsPx[selectedIndex]
    val indicatorCenter = remember(labels, density.fontScale) {
        Animatable(targetCenterPx)
    }
    val indicatorWidth = remember(labels, density.fontScale) {
        Animatable(targetWidthPx)
    }
    val moveProgress = remember(labels, density.fontScale) {
        Animatable(1f)
    }
    val scope = rememberCoroutineScope()
    var dragging by remember { mutableStateOf(false) }
    var moving by remember { mutableStateOf(false) }
    var moveStartLeftPx by remember { mutableStateOf(0f) }
    var moveStartRightPx by remember { mutableStateOf(0f) }
    var moveEndLeftPx by remember { mutableStateOf(0f) }
    var moveEndRightPx by remember { mutableStateOf(0f) }
    var moveForward by remember { mutableStateOf(true) }
    var dragCenterPx by remember { mutableStateOf<Float?>(null) }
    var dragWidthPx by remember { mutableStateOf<Float?>(null) }
    var dragStartCenterPx by remember { mutableStateOf(0f) }
    var dragStartPointerX by remember { mutableStateOf(0f) }
    var dragPointerCenterPx by remember { mutableStateOf(0f) }
    var dragMovingForward by remember { mutableStateOf(true) }
    val indicatorActive = dragging
    val indicatorScale by animateFloatAsState(
        targetValue = if (indicatorActive) FlutterDesignMotion.CategoryIndicatorDragScale else 1f,
        animationSpec = tween(
            durationMillis = if (reduced) 0 else FlutterDesignMotion.CategoryIndicatorScaleMillis,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "app-category-indicator-scale",
    )
    val indicatorThickness by animateDpAsState(
        targetValue = if (indicatorActive) {
            FlutterDesignMotion.CategoryIndicatorDragThickness.dp
        } else {
            FlutterDesignMotion.CategoryIndicatorThickness.dp
        },
        animationSpec = tween(
            durationMillis = if (reduced) 0 else FlutterDesignMotion.CategoryIndicatorScaleMillis,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "app-category-indicator-thickness",
    )

    fun elasticEdges(
        startLeft: Float,
        startRight: Float,
        endLeft: Float,
        endRight: Float,
        progress: Float,
        movingForward: Boolean,
        applyMoveCurve: Boolean = true,
    ): Pair<Float, Float> {
        val clampedProgress = progress.coerceIn(0f, 1f)
        val t = if (applyMoveCurve) {
            FlutterDesignMotion.Ease.transform(clampedProgress)
        } else {
            clampedProgress
        }
        val accelerate = 1f - cos(t * PI.toFloat() / 2f)
        val decelerate = sin(t * PI.toFloat() / 2f)
        val leftFraction = if (movingForward) accelerate else decelerate
        val rightFraction = if (movingForward) decelerate else accelerate
        return Pair(
            startLeft + (endLeft - startLeft) * leftFraction,
            startRight + (endRight - startRight) * rightFraction,
        )
    }

    fun geometryAtMoveProgress(progress: Float): Pair<Float, Float> =
        elasticEdges(
            startLeft = moveStartLeftPx,
            startRight = moveStartRightPx,
            endLeft = moveEndLeftPx,
            endRight = moveEndRightPx,
            progress = progress,
            movingForward = moveForward,
        )

    LaunchedEffect(targetCenterPx, targetWidthPx, dragging, reduced) {
        if (dragging) return@LaunchedEffect
        val startGeometry = if (moving) {
            geometryAtMoveProgress(moveProgress.value)
        } else {
            Pair(
                indicatorCenter.value - indicatorWidth.value / 2f,
                indicatorCenter.value + indicatorWidth.value / 2f,
            )
        }
        val endLeft = targetCenterPx - targetWidthPx / 2f
        val endRight = targetCenterPx + targetWidthPx / 2f
        indicatorCenter.snapTo((startGeometry.first + startGeometry.second) / 2f)
        indicatorWidth.snapTo(startGeometry.second - startGeometry.first)
        if (reduced) {
            moving = false
            indicatorCenter.snapTo(targetCenterPx)
            indicatorWidth.snapTo(targetWidthPx)
            return@LaunchedEffect
        }
        if (
            abs(startGeometry.first - endLeft) < 0.01f &&
            abs(startGeometry.second - endRight) < 0.01f
        ) {
            moving = false
            return@LaunchedEffect
        }
        moveStartLeftPx = startGeometry.first
        moveStartRightPx = startGeometry.second
        moveEndLeftPx = endLeft
        moveEndRightPx = endRight
        moveForward = targetCenterPx >= (startGeometry.first + startGeometry.second) / 2f
        moveProgress.snapTo(0f)
        moving = true
        moveProgress.animateTo(
            targetValue = 1f,
            animationSpec = tween(
                durationMillis = FlutterDesignMotion.CategoryIndicatorMoveMillis,
                easing = LinearEasing,
            ),
        )
        indicatorCenter.snapTo(targetCenterPx)
        indicatorWidth.snapTo(targetWidthPx)
        moving = false
    }

    val moveGeometry = geometryAtMoveProgress(moveProgress.value)
    val displayCenterPx = when {
        dragging -> dragCenterPx ?: indicatorCenter.value
        moving -> (moveGeometry.first + moveGeometry.second) / 2f
        else -> indicatorCenter.value
    }
    val displayWidthPx = when {
        dragging -> dragWidthPx ?: indicatorWidth.value
        moving -> moveGeometry.second - moveGeometry.first
        else -> indicatorWidth.value
    }

    fun nearestIndex(center: Float): Int {
        var nearest = 0
        var nearestDistance = Float.MAX_VALUE
        centersPx.forEachIndexed { index, candidate ->
            val distance = abs(center - candidate)
            if (distance < nearestDistance) {
                nearest = index
                nearestDistance = distance
            }
        }
        return nearest
    }

    fun geometryForIndex(index: Int): Pair<Float, Float> {
        val bounded = index.coerceIn(0, centersPx.lastIndex)
        val center = centersPx[bounded]
        val halfWidth = indicatorWidthsPx[bounded] / 2f
        return Pair(center - halfWidth, center + halfWidth)
    }

    fun boundedGeometry(left: Float, right: Float, contentWidthPx: Float): Pair<Float, Float> {
        val width = min(right - left, contentWidthPx)
        val center = if (contentWidthPx <= width) {
            contentWidthPx / 2f
        } else {
            ((left + right) / 2f).coerceIn(width / 2f, contentWidthPx - width / 2f)
        }
        return Pair(center - width / 2f, center + width / 2f)
    }

    fun dragGeometryForCenter(
        center: Float,
        movingForward: Boolean,
        contentWidthPx: Float,
    ): Pair<Float, Float> {
        if (centersPx.size == 1) {
            val only = geometryForIndex(0)
            return boundedGeometry(only.first, only.second, contentWidthPx)
        }
        val clampedCenter = center.coerceIn(centersPx.first(), centersPx.last())
        if (clampedCenter <= centersPx.first()) {
            val first = geometryForIndex(0)
            return boundedGeometry(first.first, first.second, contentWidthPx)
        }
        if (clampedCenter >= centersPx.last()) {
            val last = geometryForIndex(centersPx.lastIndex)
            return boundedGeometry(last.first, last.second, contentWidthPx)
        }
        for (index in 0 until centersPx.lastIndex) {
            val start = centersPx[index]
            val end = centersPx[index + 1]
            if (clampedCenter > end) continue
            val span = end - start
            val progress = if (span == 0f) {
                0f
            } else {
                ((clampedCenter - start) / span).coerceIn(0f, 1f)
            }
            val from = geometryForIndex(index)
            val to = geometryForIndex(index + 1)
            val source = if (movingForward) from else to
            val target = if (movingForward) to else from
            val edgeProgress = if (movingForward) progress else 1f - progress
            val geometry = elasticEdges(
                startLeft = source.first,
                startRight = source.second,
                endLeft = target.first,
                endRight = target.second,
                progress = edgeProgress,
                movingForward = movingForward,
                applyMoveCurve = false,
            )
            return boundedGeometry(geometry.first, geometry.second, contentWidthPx)
        }
        val last = geometryForIndex(centersPx.lastIndex)
        return boundedGeometry(last.first, last.second, contentWidthPx)
    }

    fun finishDrag(center: Float, contentWidthPx: Float) {
        val target = nearestIndex(center)
        val startCenter = dragCenterPx ?: center
        val startWidth = dragWidthPx ?: run {
            val geometry = dragGeometryForCenter(
                startCenter,
                movingForward = dragMovingForward,
                contentWidthPx = contentWidthPx,
            )
            geometry.second - geometry.first
        }
        scope.launch {
            indicatorCenter.snapTo(startCenter)
            indicatorWidth.snapTo(startWidth)
            dragCenterPx = null
            dragWidthPx = null
            dragging = false
            if (target != currentSelectedIndex) currentOnSelected(target)
        }
    }

    Surface(
        modifier = modifier.fillMaxWidth().height(52.dp),
        color = MaterialTheme.colorScheme.surface,
    ) {
        Row(Modifier.fillMaxSize(), verticalAlignment = Alignment.CenterVertically) {
            BoxWithConstraints(Modifier.weight(1f).fillMaxHeight()) {
                val labelContentWidthPx = horizontalPaddingPx * 2f +
                    labelWidthsPx.sum() +
                    labelGapPx * (labels.size - 1)
                val contentWidthPx = max(
                    with(density) { maxWidth.toPx() },
                    labelContentWidthPx,
                )
                fun beginDrag(pointerX: Float) {
                    dragging = true
                    dragStartCenterPx = indicatorCenter.value
                    dragStartPointerX = pointerX
                    dragPointerCenterPx = dragStartCenterPx
                    dragMovingForward = true
                    dragCenterPx = indicatorCenter.value
                    dragWidthPx = indicatorWidth.value
                }

                fun updateDrag(pointerX: Float) {
                    val proposed = dragStartCenterPx + pointerX - dragStartPointerX
                    if (proposed != dragPointerCenterPx) {
                        dragMovingForward = proposed > dragPointerCenterPx
                    }
                    val geometry = dragGeometryForCenter(
                        proposed,
                        movingForward = dragMovingForward,
                        contentWidthPx = contentWidthPx,
                    )
                    val boundedCenter = (geometry.first + geometry.second) / 2f
                    dragPointerCenterPx = proposed.coerceIn(
                        centersPx.first(),
                        centersPx.last(),
                    )
                    dragCenterPx = boundedCenter
                    dragWidthPx = geometry.second - geometry.first
                    val nextIndex = nearestIndex(
                        proposed.coerceIn(centersPx.first(), centersPx.last()),
                    )
                    if (nextIndex != currentSelectedIndex) {
                        currentOnSelected(nextIndex)
                    }
                }

                val scrollState = rememberScrollState()
                Box(Modifier.fillMaxSize().horizontalScroll(scrollState)) {
                    Box(
                        Modifier
                            .width(with(density) { contentWidthPx.toDp() })
                            .height(52.dp)
                            .pointerInput(centersPx, indicatorWidthsPx, selectedIndex) {
                                awaitEachGesture {
                                    val down = awaitFirstDown(requireUnconsumed = false)
                                    if (down.type != PointerType.Mouse) {
                                        return@awaitEachGesture
                                    }
                                    val slotHalfPx = indicatorWidthsPx[selectedIndex] / 2f +
                                        with(density) { 12.dp.toPx() }
                                    if (abs(down.position.x - centersPx[selectedIndex]) > slotHalfPx) {
                                        return@awaitEachGesture
                                    }
                                    // Pressing the selected label or its underline
                                    // grabs the indicator immediately, before any move.
                                    beginDrag(down.position.x)
                                    while (true) {
                                        val event = awaitPointerEvent()
                                        val change = event.changes.firstOrNull { it.id == down.id }
                                        if (change == null) {
                                            finishDrag(dragCenterPx ?: indicatorCenter.value, contentWidthPx)
                                            break
                                        }
                                        if (!change.pressed) {
                                            finishDrag(dragCenterPx ?: indicatorCenter.value, contentWidthPx)
                                            break
                                        }
                                        change.consume()
                                        updateDrag(change.position.x)
                                    }
                                }
                            },
                    ) {
                        Row(Modifier.padding(horizontal = 20.dp)) {
                            labels.forEachIndexed { index, label ->
                                Box(
                                    modifier = Modifier
                                        .width(labelWidths[index] + 24.dp)
                                        .height(52.dp)
                                        .clickable { onSelected(index) },
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Text(
                                        text = label,
                                        color = if (selectedIndex == index) {
                                            MaterialTheme.colorScheme.primary
                                        } else {
                                            MaterialTheme.colorScheme.onSurfaceVariant
                                        },
                                        style = labelStyle,
                                        maxLines = 1,
                                    )
                                }
                            }
                        }
                        Box(
                            Modifier
                                .align(Alignment.BottomStart)
                                .offset {
                                    IntOffset(
                                        (displayCenterPx - displayWidthPx / 2f).roundToInt(),
                                        0,
                                    )
                                }
                                .width(with(density) { displayWidthPx.toDp() })
                                .height(24.dp)
                                .pointerInput(centersPx, indicatorWidthsPx) {
                                    detectDragGesturesAfterLongPress(
                                        onDragStart = { offset ->
                                            beginDrag(offset.x)
                                        },
                                        onDrag = { change, _ ->
                                            change.consume()
                                            updateDrag(change.position.x)
                                        },
                                        onDragEnd = {
                                            finishDrag(dragCenterPx ?: indicatorCenter.value, contentWidthPx)
                                        },
                                        onDragCancel = {
                                            finishDrag(dragCenterPx ?: indicatorCenter.value, contentWidthPx)
                                        },
                                    )
                                },
                            contentAlignment = Alignment.BottomCenter,
                        ) {
                            Box(
                                Modifier
                                    .fillMaxWidth()
                                    .height(indicatorThickness)
                                    .graphicsLayer {
                                        scaleX = indicatorScale
                                        scaleY = indicatorScale
                                        transformOrigin = TransformOrigin(0.5f, 1f)
                                    }
                                    .background(
                                        color = MaterialTheme.colorScheme.primary,
                                        shape = RoundedCornerShape(
                                            topStart = 3.dp,
                                            topEnd = 3.dp,
                                        ),
                                    ),
                            )
                        }
                    }
                }
            }
            Row(
                modifier = Modifier
                    .fillMaxHeight()
                    .padding(end = 12.dp),
                horizontalArrangement = Arrangement.End,
                verticalAlignment = Alignment.CenterVertically,
                content = actions,
            )
        }
    }
}

data class AppSettingsSection(
    val title: String,
    val content: @Composable ColumnScope.() -> Unit,
)

data class AppSettingsCategory(
    val label: String,
    val sections: List<AppSettingsSection>,
)

@Composable
fun AppSettingsPage(
    categories: List<AppSettingsCategory>,
    onSave: () -> Unit,
    onRestoreDefaults: () -> Unit,
    modifier: Modifier = Modifier,
    title: String = "设置",
    subtitle: String? = null,
    leading: (@Composable () -> Unit)? = null,
    initialCategoryIndex: Int = 0,
    onCategorySelected: (Int) -> Unit = {},
    saveEnabled: Boolean = true,
    restoreDefaultsEnabled: Boolean = true,
) {
    require(categories.isNotEmpty()) { "AppSettingsPage requires at least one category." }
    require(initialCategoryIndex in categories.indices) {
        "initialCategoryIndex must be inside categories."
    }

    var selectedCategoryIndex by remember(initialCategoryIndex) {
        mutableStateOf(initialCategoryIndex)
    }
    var confirmRestoreDefaults by remember { mutableStateOf(false) }
    val safeSelectedIndex = selectedCategoryIndex.coerceIn(categories.indices)

    if (confirmRestoreDefaults) {
        AlertDialog(
            onDismissRequest = { confirmRestoreDefaults = false },
            title = { Text("恢复默认设置？") },
            text = { Text("此操作会重置全部设置，且不会自动保存。") },
            confirmButton = {
                TextButton(
                    onClick = {
                        confirmRestoreDefaults = false
                        onRestoreDefaults()
                    },
                ) {
                    Text(
                        text = "恢复默认",
                        color = MaterialTheme.colorScheme.error,
                    )
                }
            },
            dismissButton = {
                TextButton(onClick = { confirmRestoreDefaults = false }) {
                    Text("取消")
                }
            },
        )
    }

    Column(modifier = modifier.fillMaxSize()) {
        AppPageHeader(title = title, subtitle = subtitle, leading = leading)
        AppCategoryBar(
            labels = categories.map { it.label },
            selectedIndex = safeSelectedIndex,
            onSelected = { index ->
                selectedCategoryIndex = index
                onCategorySelected(index)
            },
            actions = {
                AppSettingsPageActions(
                    saveEnabled = saveEnabled,
                    restoreDefaultsEnabled = restoreDefaultsEnabled,
                    onSave = onSave,
                    onRestoreDefaults = { confirmRestoreDefaults = true },
                )
            },
        )
        AppContentPageSwitcher(
            target = safeSelectedIndex,
            modifier = Modifier.weight(1f),
        ) { index ->
            AppSettingsCategoryContent(categories[index])
        }
    }
}

@Composable
private fun AppSettingsPageActions(
    saveEnabled: Boolean,
    restoreDefaultsEnabled: Boolean,
    onSave: () -> Unit,
    onRestoreDefaults: () -> Unit,
) {
    if (LocalConfiguration.current.screenWidthDp < 720) {
        IconButton(
            onClick = onSave,
            enabled = saveEnabled,
        ) {
            Icon(Icons.Outlined.Check, contentDescription = "保存")
        }
        IconButton(
            onClick = onRestoreDefaults,
            enabled = restoreDefaultsEnabled,
        ) {
            Icon(Icons.Outlined.Refresh, contentDescription = "恢复默认")
        }
        return
    }

    FilledTonalButton(
        onClick = onSave,
        enabled = saveEnabled,
    ) {
        Icon(Icons.Outlined.Check, contentDescription = null, modifier = Modifier.size(18.dp))
        Spacer(Modifier.width(6.dp))
        Text("保存")
    }
    Spacer(Modifier.width(8.dp))
    TextButton(
        onClick = onRestoreDefaults,
        enabled = restoreDefaultsEnabled,
    ) {
        Icon(Icons.Outlined.Refresh, contentDescription = null, modifier = Modifier.size(18.dp))
        Spacer(Modifier.width(6.dp))
        Text("恢复默认")
    }
}

@Composable
private fun AppSettingsCategoryContent(category: AppSettingsCategory) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(start = 32.dp, top = 28.dp, end = 32.dp, bottom = 48.dp),
    ) {
        category.sections.forEach { section ->
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 24.dp),
            ) {
                Text(
                    text = section.title,
                    modifier = Modifier.padding(start = 8.dp, end = 8.dp, bottom = 8.dp),
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.Bold,
                    color = MaterialTheme.colorScheme.primary,
                )
                section.content(this)
            }
        }
    }
}

/** Same-page replacement only: 220ms fade + 12dp settle, never independent-page shared-axis travel. */
@Composable
fun <T : Any> AppContentPageSwitcher(
    target: T,
    modifier: Modifier = Modifier,
    animateInitial: Boolean = false,
    content: @Composable (T) -> Unit,
) {
    val reduced = flutterDesignReducedMotion()
    var initialEntered by remember(animateInitial, reduced) {
        mutableStateOf(!animateInitial || reduced)
    }
    LaunchedEffect(animateInitial, reduced) {
        if (animateInitial && !reduced) initialEntered = true
    }
    val initialAlpha by animateFloatAsState(
        targetValue = if (initialEntered) 1f else 0f,
        animationSpec = tween(
            durationMillis = if (reduced) 0 else FlutterDesignMotion.ContentPageSwitcherMillis,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "app-content-page-switcher-initial-alpha",
    )
    val contentOffsetPx = with(LocalDensity.current) { 12.dp.roundToPx() }
    AnimatedContent(
        targetState = target,
        modifier = modifier.graphicsLayer {
            alpha = initialAlpha
            translationX = contentOffsetPx * (1f - initialAlpha)
        },
        transitionSpec = {
            if (reduced) {
                EnterTransition.None togetherWith ExitTransition.None
            } else {
                (fadeIn(
                    tween(
                        FlutterDesignMotion.ContentPageSwitcherMillis,
                        easing = FlutterDesignMotion.EaseOutCubic,
                    ),
                ) + slideInHorizontally(
                    animationSpec = tween(
                        FlutterDesignMotion.ContentPageSwitcherMillis,
                        easing = FlutterDesignMotion.EaseOutCubic,
                    ),
                    initialOffsetX = { contentOffsetPx },
                )) togetherWith fadeOut(
                    tween(
                        FlutterDesignMotion.ContentPageSwitcherMillis,
                        easing = FlutterDesignMotion.EaseInCubic,
                    ),
                )
            }
        },
        label = "app-content-page-switcher",
    ) { targetState ->
        key(targetState) { content(targetState) }
    }
}

@Composable
fun AppMasterDetailSelectionItem(
    selected: Boolean,
    onClick: () -> Unit,
    title: @Composable () -> Unit,
    modifier: Modifier = Modifier,
    subtitle: (@Composable () -> Unit)? = null,
    leading: (@Composable () -> Unit)? = null,
    trailing: (@Composable () -> Unit)? = null,
) {
    val reduced = flutterDesignReducedMotion()
    val containerColor by animateColorAsState(
        targetValue = if (selected) {
            MaterialTheme.colorScheme.secondaryContainer
        } else {
            Color.Transparent
        },
        animationSpec = tween(
            durationMillis = if (reduced) 0 else 160,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "app-master-detail-selection",
    )
    Surface(
        onClick = onClick,
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        color = containerColor,
        contentColor = if (selected) {
            MaterialTheme.colorScheme.onSecondaryContainer
        } else {
            MaterialTheme.colorScheme.onSurface
        },
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .requiredHeight(56.dp)
                .padding(horizontal = 16.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (leading != null) {
                leading()
                Spacer(Modifier.width(10.dp))
            }
            Column(Modifier.weight(1f)) {
                title()
                if (subtitle != null) {
                    Spacer(Modifier.height(2.dp))
                    subtitle()
                }
            }
            if (trailing != null) trailing()
        }
    }
}

@Composable
fun AppMasterDetailPaneHeader(
    title: String,
    modifier: Modifier = Modifier,
    subtitle: String? = null,
    leading: (@Composable () -> Unit)? = null,
    actions: @Composable RowScope.() -> Unit = {},
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .windowInsetsPadding(
                WindowInsets.safeDrawing.only(
                    WindowInsetsSides.Top + WindowInsetsSides.Horizontal,
                ),
            )
            .heightIn(min = if (subtitle == null) 72.dp else 84.dp)
            .padding(8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            modifier = Modifier.size(48.dp),
            contentAlignment = Alignment.Center,
        ) {
            if (leading != null) leading()
        }
        Spacer(Modifier.width(4.dp))
        Column(Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.SemiBold,
                color = MaterialTheme.colorScheme.onSurface,
                maxLines = 1,
            )
            if (subtitle != null) {
                Spacer(Modifier.height(2.dp))
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    maxLines = 1,
                )
            }
        }
        actions()
    }
}


@Composable
fun AppPageHeader(
    title: String,
    modifier: Modifier = Modifier,
    subtitle: String? = null,
    leading: (@Composable () -> Unit)? = null,
    actions: @Composable ColumnScope.() -> Unit = {},
) {
    Surface(modifier.fillMaxWidth(), color = MaterialTheme.colorScheme.surface) {
        Row(
            Modifier.padding(start = 24.dp, top = 24.dp, end = 16.dp, bottom = 18.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (leading != null) {
                Box(
                    modifier = Modifier.size(48.dp),
                    contentAlignment = Alignment.Center,
                ) { leading() }
                Spacer(Modifier.width(10.dp))
            }
            Column(Modifier.weight(1f)) {
                Text(title, style = MaterialTheme.typography.headlineMedium)
                if (subtitle != null) {
                    Spacer(Modifier.height(4.dp))
                    Text(
                        subtitle,
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
            Column(content = actions)
        }
    }
}


sealed interface AppActionMenuEntry

data class AppActionMenuItem(
    val label: String,
    val icon: ImageVector,
    val onPressed: (() -> Unit)?,
    val shortcut: String? = null,
    val destructive: Boolean = false,
) : AppActionMenuEntry

data class AppActionSubmenu(
    val label: String,
    val icon: ImageVector,
    val entries: List<AppActionMenuEntry>,
    val wide: Boolean = false,
) : AppActionMenuEntry

data object AppActionMenuDivider : AppActionMenuEntry

data class AppActionMenuMetrics(
    val rowHeight: Dp,
    val horizontalPadding: Dp,
    val verticalPadding: Dp,
    val menuRadius: Dp,
    val itemRadius: Dp,
    val iconSize: Dp,
    val iconGap: Dp,
    val shortcutGap: Dp,
) {
    companion object {
                val ScreenEdgeInset = 8.dp
        val RootAlignmentGap = 8.dp
        const val SubmenuOverlapPx = 1
    }
}

@Composable
private fun rememberAppActionMenuMetrics(): AppActionMenuMetrics {
    val fontScale = LocalDensity.current.fontScale
    val accessibilityScale = sqrt(fontScale.coerceIn(1f, 2f))
    val scale = accessibilityScale.coerceIn(1f, 1.25f)
    return AppActionMenuMetrics(
        rowHeight = (36f * scale).coerceIn(36f, 48f).dp,
        horizontalPadding = (28f * scale).coerceIn(24f, 32f).dp,
        verticalPadding = (8f * scale).coerceIn(6f, 10f).dp,
        menuRadius = (14f * scale).coerceIn(12f, 18f).dp,
        itemRadius = (12f * scale).coerceIn(10f, 16f).dp,
        iconSize = (18f * scale).coerceIn(17f, 20f).dp,
        iconGap = (20f * scale).coerceIn(16f, 24f).dp,
        shortcutGap = (16f * scale).coerceIn(12f, 20f).dp,
    )
}

@Composable
private fun appActionMenuWidth(
    entries: List<AppActionMenuEntry>,
    metrics: AppActionMenuMetrics,
    wide: Boolean = false,
): Dp {
    val configuration = LocalConfiguration.current
    val density = LocalDensity.current
    val measurer = rememberTextMeasurer()
    val textStyle = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Normal)
    fun textWidth(text: String): Float = with(density) {
        measurer.measure(
            text = AnnotatedString(text),
            style = textStyle,
            maxLines = 1,
        ).size.width.toDp().value
    }

    val availableWidth = max(0f, configuration.screenWidthDp.toFloat() - 16f)
    val maximumWidth = min(availableWidth, if (wide) 420f else 360f)
    if (maximumWidth <= 0f) return 0.dp
    var widest = 0f
    for (entry in entries) {
        val measured = when (entry) {
            AppActionMenuDivider -> continue
            is AppActionMenuItem -> {
                var width = metrics.horizontalPadding.value * 2f +
                    metrics.iconSize.value + metrics.iconGap.value + textWidth(entry.label)
                entry.shortcut?.let {
                    width += metrics.shortcutGap.value + textWidth(it)
                }
                width
            }
            is AppActionSubmenu -> metrics.horizontalPadding.value * 2f +
                metrics.iconSize.value + metrics.iconGap.value + textWidth(entry.label) + 24f
        }
        widest = max(widest, measured)
    }
    val minimumWidth = min(176f, maximumWidth)
    return widest.coerceIn(minimumWidth, maximumWidth).dp
}

internal fun resolveAppMenuPopupPosition(
    anchorBounds: IntRect,
    windowSize: IntSize,
    layoutDirection: LayoutDirection,
    popupContentSize: IntSize,
    submenu: Boolean,
    edgeInsetPx: Int,
    rootGapPx: Int,
    overlapPx: Int,
    parentPopupOrigin: IntOffset = IntOffset.Zero,
): IntOffset {
    val resolvedAnchor = if (submenu) {
        IntRect(
            left = anchorBounds.left + parentPopupOrigin.x,
            top = anchorBounds.top + parentPopupOrigin.y,
            right = anchorBounds.right + parentPopupOrigin.x,
            bottom = anchorBounds.bottom + parentPopupOrigin.y,
        )
    } else {
        anchorBounds
    }

    val minX = edgeInsetPx
    val maxX = max(minX, windowSize.width - edgeInsetPx - popupContentSize.width)
    val x = if (submenu) {
        val rightCandidate = resolvedAnchor.right - overlapPx
        val leftCandidate = resolvedAnchor.left - popupContentSize.width + overlapPx
        val preferred = if (layoutDirection == LayoutDirection.Ltr) rightCandidate else leftCandidate
        val fallback = if (layoutDirection == LayoutDirection.Ltr) leftCandidate else rightCandidate
        when {
            preferred in minX..maxX -> preferred
            fallback in minX..maxX -> fallback
            else -> preferred.coerceIn(minX, maxX)
        }
    } else {
        val startCandidate = if (layoutDirection == LayoutDirection.Ltr) {
            resolvedAnchor.left
        } else {
            resolvedAnchor.right - popupContentSize.width
        }
        val endCandidate = if (layoutDirection == LayoutDirection.Ltr) {
            resolvedAnchor.right - popupContentSize.width
        } else {
            resolvedAnchor.left
        }
        when {
            startCandidate in minX..maxX -> startCandidate
            endCandidate in minX..maxX -> endCandidate
            else -> startCandidate.coerceIn(minX, maxX)
        }
    }

    val minY = edgeInsetPx
    val maxY = max(minY, windowSize.height - edgeInsetPx - popupContentSize.height)
    val y = if (submenu) {
        resolvedAnchor.top.coerceIn(minY, maxY)
    } else {
        val below = resolvedAnchor.bottom + rootGapPx
        val above = resolvedAnchor.top - rootGapPx - popupContentSize.height
        when {
            below <= maxY -> below
            above >= minY -> above
            else -> below.coerceIn(minY, maxY)
        }
    }
    return IntOffset(x, y)
}

private class AppMenuPopupOrigin(
    var value: IntOffset = IntOffset.Zero,
)

private class AppMenuPositionProvider(
    private val submenu: Boolean,
    private val edgeInsetPx: Int,
    private val rootGapPx: Int,
    private val overlapPx: Int,
    private val parentPopupOrigin: AppMenuPopupOrigin?,
    private val ownPopupOrigin: AppMenuPopupOrigin,
) : PopupPositionProvider {
    override fun calculatePosition(
        anchorBounds: IntRect,
        windowSize: IntSize,
        layoutDirection: LayoutDirection,
        popupContentSize: IntSize,
    ): IntOffset = resolveAppMenuPopupPosition(
        anchorBounds = anchorBounds,
        windowSize = windowSize,
        layoutDirection = layoutDirection,
        popupContentSize = popupContentSize,
        submenu = submenu,
        edgeInsetPx = edgeInsetPx,
        rootGapPx = rootGapPx,
        overlapPx = overlapPx,
        parentPopupOrigin = parentPopupOrigin?.value ?: IntOffset.Zero,
    ).also { ownPopupOrigin.value = it }
}


@Composable
fun AppAdaptiveActionMenu(
    entries: List<AppActionMenuEntry>,
    modifier: Modifier = Modifier,
    trigger: @Composable ((() -> Unit) -> Unit),
) {
    var expanded by remember { mutableStateOf(false) }
    val metrics = rememberAppActionMenuMetrics()
    val menuWidth = appActionMenuWidth(entries, metrics)
    Box(modifier.wrapContentSize()) {
        trigger { expanded = !expanded }
        AppActionMenuPopup(
            entries = entries,
            width = menuWidth,
            metrics = metrics,
            expanded = expanded,
            submenu = false,
            onDismissRequest = { expanded = false },
            onRootClose = { expanded = false },
        )
    }
}

@Composable
private fun AppActionMenuPopup(
    entries: List<AppActionMenuEntry>,
    width: Dp,
    metrics: AppActionMenuMetrics,
    expanded: Boolean,
    submenu: Boolean,
    onDismissRequest: () -> Unit,
    onRootClose: () -> Unit,
    parentPopupOrigin: AppMenuPopupOrigin? = null,
) {

    val reducedMotion = flutterDesignReducedMotion()
    val progress = remember { Animatable(if (expanded) 1f else 0f) }
    var mounted by remember { mutableStateOf(expanded) }
    var closing by remember { mutableStateOf(false) }

    LaunchedEffect(expanded, reducedMotion) {
        if (reducedMotion) {
            progress.snapTo(if (expanded) 1f else 0f)
            mounted = expanded
            closing = false
            return@LaunchedEffect
        }
        if (expanded) {
            mounted = true
            closing = false
            val duration = (FlutterDesignMotion.MenuOpenMillis * (1f - progress.value))
                .roundToInt()
                .coerceAtLeast(1)
            progress.animateTo(
                1f,
                animationSpec = tween(durationMillis = duration, easing = LinearEasing),
            )
        } else if (mounted) {
            closing = true
            val duration = (FlutterDesignMotion.MenuCloseMillis * progress.value)
                .roundToInt()
                .coerceAtLeast(1)
            progress.animateTo(
                0f,
                animationSpec = tween(durationMillis = duration, easing = LinearEasing),
            )
            mounted = false
            closing = false
        }
    }

    if (!mounted) return

    val controllerValue = progress.value.coerceIn(0f, 1f)
        val heightFactor = if (closing) {
        if (controllerValue <= 0f) {
            0f
        } else {
            0.35f + 0.65f * FlutterDesignMotion.reverse(
                FlutterDesignMotion.MaterialEmphasizedAccelerate,
            ).transform(controllerValue)
        }
    } else {
        FlutterDesignMotion.MenuPanelHeightForwardEasing.transform(controllerValue)
    }
    val panelOpacity = if (closing) {
        val fadeEnd = 1f / 3f
        if (controllerValue >= fadeEnd) 1f else (controllerValue / fadeEnd).coerceIn(0f, 1f)
    } else {
        val fadeEnd = FlutterDesignMotion.MenuPanelOpenFadeMillis.toFloat() /
            FlutterDesignMotion.MenuOpenMillis.toFloat()
        if (controllerValue >= fadeEnd) 1f else (controllerValue / fadeEnd).coerceIn(0f, 1f)
    }

    val fullHeightValue = metrics.verticalPadding.value * 2f + entries.sumOf { entry ->
        when (entry) {
            AppActionMenuDivider -> (metrics.verticalPadding.value * 2f + 1f).toDouble()
            else -> metrics.rowHeight.value.toDouble()
        }
    }.toFloat()
        val fullHeight = fullHeightValue.dp
    val animatedHeight = (fullHeightValue * heightFactor.coerceIn(0f, 1f)).dp
    val density = LocalDensity.current
    val popupOrigin = remember { AppMenuPopupOrigin() }
    val positionProvider = remember(submenu, density, parentPopupOrigin) {
        with(density) {
            AppMenuPositionProvider(
                submenu = submenu,
                edgeInsetPx = AppActionMenuMetrics.ScreenEdgeInset.roundToPx(),
                rootGapPx = AppActionMenuMetrics.RootAlignmentGap.roundToPx(),
                overlapPx = AppActionMenuMetrics.SubmenuOverlapPx,
                parentPopupOrigin = parentPopupOrigin,
                ownPopupOrigin = popupOrigin,
            )
        }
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
        val shape = RoundedCornerShape(metrics.menuRadius)
        val colors = MaterialTheme.colorScheme
        val tintAlpha = ((4.5f * ln(6f + 1f)) + 2f) / 100f
        val backgroundColor = colors.surfaceTint.copy(alpha = tintAlpha).compositeOver(colors.surfaceContainerHigh)

        Surface(
            modifier = Modifier
                .width(width)
                .height(animatedHeight)
                .graphicsLayer {
                    alpha = panelOpacity
                    ambientShadowColor = Color.Black.copy(alpha = 0.32f)
                    spotShadowColor = Color.Black.copy(alpha = 0.32f)
                }
                .clip(shape)
                .clipToBounds(),
            shape = shape,
            color = backgroundColor,
            tonalElevation = 6.dp,
            shadowElevation = 6.dp,
            border = BorderStroke(
                1.dp,
                colors.outlineVariant.copy(alpha = 0.36f),
            ),
        ) {
            Column(
                Modifier
                    .fillMaxWidth()
                    .requiredHeight(fullHeight)
                    .padding(vertical = metrics.verticalPadding),
            ) {
                entries.forEachIndexed { index, entry ->
                    val itemAlpha = appActionMenuItemAlpha(
                        index = index,
                        count = entries.size,
                        progress = controllerValue,
                        closing = closing,
                    )
                    when (entry) {
                        AppActionMenuDivider -> HorizontalDivider(
                            modifier = Modifier
                                .padding(vertical = metrics.verticalPadding)
                                .graphicsLayer { alpha = itemAlpha },
                            color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.45f),
                        )
                        is AppActionMenuItem -> AppActionMenuItemRow(
                            entry = entry,
                            metrics = metrics,
                            modifier = Modifier.graphicsLayer { alpha = itemAlpha },
                            onClick = {
                                onRootClose()
                                entry.onPressed?.invoke()
                            },
                        )
                        is AppActionSubmenu -> {
                            var submenuExpanded by remember(entry) { mutableStateOf(false) }
                            val submenuWidth = appActionMenuWidth(entry.entries, metrics, entry.wide)
                            Box(Modifier.graphicsLayer { alpha = itemAlpha }) {
                                AppActionSubmenuRow(
                                    entry = entry,
                                    metrics = metrics,
                                    onClick = { submenuExpanded = true },
                                )
                                                                AppActionMenuPopup(
                                    entries = entry.entries,
                                    width = submenuWidth,
                                    metrics = metrics,
                                    expanded = submenuExpanded,
                                    submenu = true,
                                    onDismissRequest = { submenuExpanded = false },
                                    onRootClose = onRootClose,
                                    parentPopupOrigin = popupOrigin,
                                )

                            }
                        }
                    }
                }
            }
        }
    }
}

private fun appActionMenuItemAlpha(
    index: Int,
    count: Int,
    progress: Float,
    closing: Boolean,
): Float {
    if (count <= 1) return progress.coerceIn(0f, 1f)
    val duration = if (closing) {
        FlutterDesignMotion.MenuItemRelativeFadeOutDuration
    } else {
        FlutterDesignMotion.MenuItemRelativeFadeInDuration
    }
    val finalOffset = if (closing) {
        1f - FlutterDesignMotion.MenuItemRelativeFadeOutDuration -
            FlutterDesignMotion.MenuItemRelativeFadeOutDelay
    } else {
        1f - FlutterDesignMotion.MenuItemRelativeFadeInDuration
    }
    val gap = finalOffset / (count - 1).toFloat()
    val start = gap * index
    val end = start + duration
    if (end <= start) return if (progress >= end) 1f else 0f
    return ((progress - start) / (end - start)).coerceIn(0f, 1f)
}

@Composable
private fun AppActionMenuItemRow(
    entry: AppActionMenuItem,
    metrics: AppActionMenuMetrics,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val colors = MaterialTheme.colorScheme
    val enabled = entry.onPressed != null
    val foreground = when {
        !enabled -> colors.onSurface.copy(alpha = 0.38f)
        entry.destructive -> colors.error
        else -> colors.onSurface
    }
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height(metrics.rowHeight)
            .clip(RoundedCornerShape(metrics.itemRadius))
            .clickable(enabled = enabled, onClick = onClick)
            .padding(horizontal = metrics.horizontalPadding),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(entry.icon, contentDescription = null, modifier = Modifier.size(metrics.iconSize), tint = foreground)
        Spacer(Modifier.width(metrics.iconGap))
        Text(
            entry.label,
            modifier = Modifier.weight(1f),
            maxLines = 1,
            color = foreground,
            style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Normal),
        )
        entry.shortcut?.let {
            Spacer(Modifier.width(metrics.shortcutGap))
            Text(
                it,
                maxLines = 1,
                color = colors.onSurfaceVariant,
                style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Normal),
            )
        }
    }
}

@Composable
private fun AppActionSubmenuRow(
    entry: AppActionSubmenu,
    metrics: AppActionMenuMetrics,
    onClick: () -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .height(metrics.rowHeight)
            .clip(RoundedCornerShape(metrics.itemRadius))
            .clickable(onClick = onClick)
            .padding(horizontal = metrics.horizontalPadding),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(entry.icon, contentDescription = null, modifier = Modifier.size(metrics.iconSize))
        Spacer(Modifier.width(metrics.iconGap))
        Text(
            entry.label,
            modifier = Modifier.weight(1f),
            maxLines = 1,
            style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Normal),
        )
        Icon(Icons.Outlined.ChevronRight, contentDescription = null, modifier = Modifier.size(24.dp))
    }
}


@Composable
fun AppMaterialDialog(
    visible: Boolean,
    onDismissRequest: () -> Unit,
    title: @Composable () -> Unit,
    text: @Composable () -> Unit,
    confirmButton: @Composable () -> Unit,
    dismissButton: @Composable (() -> Unit)? = null,
) {
            val reduced = flutterDesignReducedMotion()
    var mounted by remember { mutableStateOf(visible) }
    var animatedVisible by remember { mutableStateOf(false) }
    LaunchedEffect(visible, reduced) {
        if (visible) {
            mounted = true
            if (reduced) {
                animatedVisible = true
            } else {
                // Ensure the dialog content is mounted for one frame in its
                // hidden state so an initial visible=true request still runs
                // the 0.80 -> 1.00 enter transition instead of appearing at
                // the final frame immediately.
                animatedVisible = false
                withFrameNanos { }
                animatedVisible = true
            }
        } else if (mounted) {
            animatedVisible = false
            if (!reduced) delay(FlutterDesignMotion.MaterialDialogExitMillis.toLong())
            mounted = false
        }
    }
    if (mounted) {
        Dialog(onDismissRequest = onDismissRequest) {
            AnimatedVisibility(
                visible = animatedVisible,
                enter = if (reduced) EnterTransition.None else fadeIn(
                    tween(
                        FlutterDesignMotion.MaterialDialogEnterMillis,
                        easing = FlutterDesignMotion.MaterialDialogEnterEasing,
                    ),
                ) + scaleIn(
                    initialScale = FlutterDesignMotion.MaterialDialogBeginScale,
                    animationSpec = tween(
                        FlutterDesignMotion.MaterialDialogEnterMillis,
                        easing = FlutterDesignMotion.MaterialDialogEnterEasing,
                    ),
                ),
                exit = if (reduced) ExitTransition.None else fadeOut(
                    tween(
                        FlutterDesignMotion.MaterialDialogExitMillis,
                        easing = FlutterDesignMotion.MaterialDialogExitEasing,
                    ),
                ),
            ) {
                Surface(shape = MaterialTheme.shapes.extraLarge, tonalElevation = 6.dp) {
                    Column(Modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                        title()
                        text()
                        Row(
                            Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.End,
                        ) {
                            dismissButton?.invoke()
                            confirmButton()
                        }
                    }
                }
            }
        }
    }
}

data class AppMultiSelectAction(
    val label: String,
    val icon: ImageVector,
    val onPressed: (() -> Unit)?,
    val destructive: Boolean = false,
)

@Composable
fun AppAdaptiveMultiSelectActionBar(
    selectedCount: Int,
    totalCount: Int,
    onToggleSelectAll: (() -> Unit)?,
    actions: List<AppMultiSelectAction>,
    modifier: Modifier = Modifier,
) {
    val allSelected = totalCount > 0 && selectedCount >= totalCount
    val density = LocalDensity.current
    val bottomSafeArea = with(density) { WindowInsets.navigationBars.getBottom(this).toDp() }
    val scrollState = rememberScrollState()
    val scope = rememberCoroutineScope()
    val hasHiddenActions by remember {
        derivedStateOf { scrollState.maxValue > 0 && scrollState.value < scrollState.maxValue - 1 }
    }
    Surface(
        modifier = modifier.fillMaxWidth().height(64.dp + bottomSafeArea),
        color = MaterialTheme.colorScheme.surfaceContainer,
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth().height(64.dp).padding(horizontal = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                TextButton(
                    onClick = { onToggleSelectAll?.invoke() },
                    enabled = onToggleSelectAll != null,
                ) {
                    Text(
                        if (allSelected) "取消全选" else "全选",
                        color = MaterialTheme.colorScheme.primary,
                    )
                }
                Text(
                    "已选 $selectedCount",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    style = MaterialTheme.typography.labelLarge,
                )
                Spacer(Modifier.width(4.dp))
                BoxWithConstraints(Modifier.weight(1f)) {
                    Row(
                        modifier = Modifier
                            .horizontalScroll(scrollState)
                            .widthIn(min = maxWidth),
                        horizontalArrangement = Arrangement.End,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        actions.forEachIndexed { index, action ->
                            if (index > 0) Spacer(Modifier.width(4.dp))
                            IconButton(
                                onClick = { action.onPressed?.invoke() },
                                enabled = action.onPressed != null,
                            ) {
                                Icon(
                                    action.icon,
                                    contentDescription = action.label,
                                    tint = if (action.destructive) {
                                        MaterialTheme.colorScheme.error
                                    } else {
                                        MaterialTheme.colorScheme.onSurface
                                    },
                                )
                            }
                        }
                    }
                }
                if (hasHiddenActions) {
                    IconButton(
                        onClick = {
                            val target = (
                                scrollState.value + scrollState.viewportSize * 0.72f
                            ).roundToInt().coerceAtMost(scrollState.maxValue)
                            scope.launch {
                                scrollState.animateScrollTo(
                                    value = target,
                                    animationSpec = tween(
                                        durationMillis = FlutterDesignMotion.MultiSelectActionScrollMillis,
                                        easing = FlutterDesignMotion.EaseOutCubic,
                                    ),
                                )
                            }
                        },
                    ) {
                        Icon(Icons.Outlined.ChevronRight, contentDescription = "更多操作")
                    }
                }
                Spacer(Modifier.width(4.dp))
            }
            Spacer(Modifier.height(bottomSafeArea))
        }
    }
}

@Composable
fun AppPinnedMultiSelectLayout(
    selectedCount: Int,
    totalCount: Int,
    onToggleSelectAll: (() -> Unit)?,
    actions: List<AppMultiSelectAction>,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
        val reduced = flutterDesignReducedMotion()
    val visible = selectedCount > 0
    val density = LocalDensity.current
    val bottomSafeArea = with(density) { WindowInsets.navigationBars.getBottom(this).toDp() }
    val reservedBottom by animateDpAsState(
        if (visible) 64.dp + bottomSafeArea else 0.dp,
        animationSpec = tween(
            if (reduced) 0 else FlutterDesignMotion.MultiSelectVisibilityMillis,
            easing = FlutterDesignMotion.EaseOutCubic,
        ),
        label = "app-pinned-multi-select-padding",
    )
    Box(modifier.fillMaxSize()) {
        Box(Modifier.fillMaxSize().padding(bottom = reservedBottom)) { content() }
        AnimatedVisibility(
            visible = visible,
            modifier = Modifier.align(Alignment.BottomCenter),
            enter = if (reduced) EnterTransition.None else fadeIn(
                tween(FlutterDesignMotion.MultiSelectVisibilityMillis, easing = FlutterDesignMotion.EaseOutCubic),
            ) + slideInVertically(
                tween(FlutterDesignMotion.MultiSelectVisibilityMillis, easing = FlutterDesignMotion.EaseOutCubic),
                initialOffsetY = { it / 4 },
            ),
            exit = if (reduced) ExitTransition.None else fadeOut(
                tween(FlutterDesignMotion.MultiSelectVisibilityMillis, easing = FlutterDesignMotion.EaseInCubic),
            ) + slideOutVertically(
                tween(FlutterDesignMotion.MultiSelectVisibilityMillis, easing = FlutterDesignMotion.EaseInCubic),
                targetOffsetY = { it / 4 },
            ),
        ) {
            AppAdaptiveMultiSelectActionBar(
                selectedCount = selectedCount,
                totalCount = totalCount,
                onToggleSelectAll = onToggleSelectAll,
                actions = actions,
            )
        }
    }
}



data class AppConversationSidebarItem(
    val id: String,
    val title: String,
    val subtitle: String? = null,
    val icon: ImageVector? = null,
    val enabled: Boolean = true,
)

data class AppConversationSidebarGroup(
    val id: String,
    val title: String,
    val subtitle: String? = null,
    val icon: ImageVector? = null,
    val items: List<AppConversationSidebarItem>,
    val initiallyExpanded: Boolean = false,
)

@Composable
fun AppAdaptiveConversationSidebar(
    items: List<AppConversationSidebarItem>,
    selectedId: String?,
    onSelected: (String) -> Unit,
    modifier: Modifier = Modifier,
    title: String = "Chats",
    headerActions: @Composable RowScope.() -> Unit = {},
    detail: @Composable (AppConversationSidebarItem?) -> Unit,
) {
    BoxWithConstraints(modifier.fillMaxSize()) {
        val wide = maxWidth >= APP_ADAPTIVE_BREAKPOINT_DP.dp
        val selected = items.firstOrNull { it.id == selectedId } ?: items.firstOrNull()
        if (wide) {
            Row(Modifier.fillMaxSize()) {
                Surface(
                    modifier = Modifier.width(APP_MASTER_DETAIL_EXPANDED_WIDTH_DP.dp).fillMaxHeight(),
                    color = MaterialTheme.colorScheme.surface,
                ) {
                    Column(Modifier.safeDrawingPadding().padding(8.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(title, modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleLarge)
                            headerActions()
                        }
                        items.forEach { item ->
                            AppConversationSidebarRow(
                                item = item,
                                selected = item.id == selected?.id,
                                onClick = { if (item.enabled) onSelected(item.id) },
                            )
                        }
                    }
                }
                Surface(
                    modifier = Modifier.weight(1f).fillMaxHeight(),
                    color = MaterialTheme.colorScheme.surfaceContainerLow,
                    shape = RoundedCornerShape(topStart = 24.dp, bottomStart = 24.dp),
                ) { detail(selected) }
            }
        } else {
            Column(Modifier.safeDrawingPadding().padding(8.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(title, modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleLarge)
                    headerActions()
                }
                items.forEach { item ->
                    AppConversationSidebarRow(
                        item = item,
                        selected = item.id == selected?.id,
                        onClick = { if (item.enabled) onSelected(item.id) },
                    )
                }
            }
        }
    }
}

@Composable
fun AppConversationSidebarRow(
    item: AppConversationSidebarItem,
    selected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    Surface(
        modifier = modifier.fillMaxWidth().padding(vertical = 2.dp).clickable(onClick = onClick),
        color = if (selected) MaterialTheme.colorScheme.secondaryContainer else Color.Transparent,
        shape = RoundedCornerShape(20.dp),
    ) {
        Row(Modifier.padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
            if (item.icon != null) {
                Icon(item.icon, contentDescription = null, modifier = Modifier.size(24.dp))
                Spacer(Modifier.width(10.dp))
            }
            Column(Modifier.weight(1f)) {
                Text(item.title, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.SemiBold)
                if (item.subtitle != null) {
                    Text(item.subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        }
    }
}

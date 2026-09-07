package com.example.kotlindesign.widgets

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.unit.dp
import kotlin.math.PI

private const val APP_TOAST_ENTRY_MILLIS = 280
private const val APP_TOAST_REVERSE_MILLIS = 280
private const val APP_TOAST_FADE_EXIT_MILLIS = 180


enum class AppToastPlacement { Bottom, TopRight, Top }

data class AppToastData(
    val id: Long,
    val message: String,
    val placement: AppToastPlacement,
    val durationMillis: Int,
    val title: String = "通知",
    val onClick: (() -> Unit)? = null,
)

/** Application-owned controller for FlutterDesign toast stacks. */
@Stable
class AppToastController {
    private var nextId = 1L
    val items = mutableStateListOf<AppToastData>()

    fun show(
        message: String,
        placement: AppToastPlacement = AppToastPlacement.Bottom,
        durationMillis: Int = 5_000,
        title: String = "通知",
        onClick: (() -> Unit)? = null,
    ): Long {
        val id = nextId++
        items += AppToastData(
            id = id,
            message = message,
            placement = placement,
            durationMillis = durationMillis,
            title = title,
            onClick = onClick,
        )
        return id
    }

    fun dismiss(id: Long) {
        items.removeAll { it.id == id }
    }

    fun clear() {
        items.clear()
    }
}

/**
 * Hosts bottom, top-right, and top toast families over stable page content.
 * Bottom toasts expose at most three rows of height before the stack scrolls.
 */
@Composable
fun AppToastHost(
    controller: AppToastController,
    modifier: Modifier = Modifier,
    child: @Composable () -> Unit,
) {
    Box(modifier.fillMaxSize()) {
        child()
        val bottom = controller.items.filter { it.placement == AppToastPlacement.Bottom }
        val topRight = controller.items.filter { it.placement == AppToastPlacement.TopRight }
        val top = controller.items.filter { it.placement == AppToastPlacement.Top }

        if (bottom.isNotEmpty()) {
            LazyColumn(
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .padding(start = 12.dp, end = 12.dp, bottom = 20.dp)
                    .widthIn(max = 560.dp)
                    .heightIn(max = 246.dp),
                reverseLayout = true,
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(bottom.asReversed(), key = { it.id }) { data ->
                    AppToastTile(data = data, onRemove = controller::dismiss)
                }
            }
        }
        if (topRight.isNotEmpty()) {
            Column(
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .padding(16.dp)
                    .widthIn(max = 360.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                topRight.takeLast(3).forEach { data ->
                    AppToastTile(data = data, onRemove = controller::dismiss)
                }
            }
        }
        if (top.isNotEmpty()) {
            Column(
                modifier = Modifier
                    .align(Alignment.TopCenter)
                    .padding(top = 16.dp, start = 16.dp, end = 16.dp)
                    .widthIn(max = 560.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                top.takeLast(3).forEach { data ->
                    AppToastTile(data = data, onRemove = controller::dismiss)
                }
            }
        }
    }
}

@Composable
private fun AppToastTile(
    data: AppToastData,
    onRemove: (Long) -> Unit,
) {
    val reduced = flutterDesignReducedMotion()
    val density = LocalDensity.current
        val entry = remember(data.id) { Animatable(if (reduced) 1f else 0f) }
    val exitAlpha = remember(data.id) { Animatable(1f) }
    val lifetime = remember(data.id) { Animatable(0f) }
    var paused by remember(data.id) { mutableStateOf(false) }
    var removing by remember(data.id) { mutableStateOf(false) }


    LaunchedEffect(data.id, reduced) {
        if (!reduced) entry.animateTo(1f, tween(APP_TOAST_ENTRY_MILLIS, easing = FlutterDesignMotion.EaseOutCubic))
        else entry.snapTo(1f)
    }
    LaunchedEffect(data.id, paused, removing) {
        if (paused || removing) return@LaunchedEffect
        val remaining = ((1f - lifetime.value) * data.durationMillis).toInt().coerceAtLeast(1)
        lifetime.animateTo(1f, tween(remaining, easing = LinearEasing))
                if (!paused && !removing) {
            removing = true
            if (!reduced) {
                if (data.placement == AppToastPlacement.TopRight) {
                    exitAlpha.animateTo(
                        0f,
                        tween(APP_TOAST_FADE_EXIT_MILLIS, easing = FlutterDesignMotion.EaseInCubic),
                    )
                } else {
                    entry.animateTo(
                        0f,
                        tween(APP_TOAST_REVERSE_MILLIS, easing = FlutterDesignMotion.EaseInCubic),
                    )
                }
            }
            onRemove(data.id)
        }

        }

    var dragPx by remember(data.id) { mutableStateOf(0f) }

    val swipeThresholdPx = with(density) { 64.dp.toPx() }

    val transform = Modifier.graphicsLayer {
        val p = entry.value
        alpha = p * exitAlpha.value
        when (data.placement) {
            AppToastPlacement.Bottom -> {
                translationX = dragPx
                translationY = (1f - p) * with(density) { 24.dp.toPx() }

                val scale = if (p < 0.65f) {
                    0.92f + (1.06f - 0.92f) * (p / 0.65f)
                } else {
                    1.06f + (1f - 1.06f) * ((p - 0.65f) / 0.35f)
                }
                scaleX = scale
                scaleY = scale
            }
            AppToastPlacement.TopRight -> {
                val scale = 1.12f - 0.12f * p
                scaleX = scale
                scaleY = scale
                transformOrigin = TransformOrigin(1f, 0f)
            }
            AppToastPlacement.Top -> {
                scaleX = p
                scaleY = 1f
                transformOrigin = TransformOrigin.Center
            }
        }
    }

            val tileModifier = Modifier
        .fillMaxWidth()
        .then(transform)
        .then(
            if (data.placement == AppToastPlacement.Bottom) {
                Modifier.pointerInput(data.id) {
                    detectHorizontalDragGestures(
                        onHorizontalDrag = { change, dragAmount ->
                            change.consume()
                            dragPx = (dragPx + dragAmount).coerceAtLeast(0f)
                        },
                        onDragCancel = { dragPx = 0f },
                        onDragEnd = {
                            val shouldDismiss = dragPx >= swipeThresholdPx
                            dragPx = 0f
                            if (shouldDismiss) onRemove(data.id)
                        },
                    )
                }
            } else {
                Modifier
            },
        )


    val customClick = data.onClick
    if (customClick != null) {
        Box(tileModifier.clickable(onClick = customClick)) {
            AppToastSurface(data = data, entry = entry.value, progress = 1f - lifetime.value)
        }
    } else {
        AppSeamlessCard(
            modifier = tileModifier,
            onExpandedChanged = { open -> paused = open },
            child = {
                AppToastSurface(data = data, entry = entry.value, progress = 1f - lifetime.value)
            },
            expandedContent = { dismiss ->
                AppToastDetail(data = data, onDismiss = dismiss)
            },
        )
    }

}

@Composable
private fun AppToastSurface(
    data: AppToastData,
    entry: Float,
    progress: Float,
) {
    Surface(
        shape = RoundedCornerShape(24.dp),
        color = MaterialTheme.colorScheme.inverseSurface,
        contentColor = MaterialTheme.colorScheme.inverseOnSurface,
        tonalElevation = 4.dp,
    ) {
        Column {
            Row(
                modifier = Modifier.padding(horizontal = 18.dp, vertical = 14.dp),
                verticalAlignment = Alignment.CenterVertically,
                        ) {
                val textModifier = Modifier
                    .weight(1f)
                    .then(
                        if (data.placement == AppToastPlacement.TopRight) {
                            Modifier.graphicsLayer {
                                alpha = entry
                                rotationZ = 10f * (1f - entry)
                                transformOrigin = TransformOrigin(0f, 0.5f)
                            }
                        } else {
                            Modifier
                        },
                    )
                Column(textModifier) {
                    Text(data.title, style = MaterialTheme.typography.titleSmall)
                    Spacer(Modifier.height(2.dp))
                    Text(data.message, maxLines = 2)
                }
            }

            LinearProgressIndicator(
                progress = progress.coerceIn(0f, 1f),
                modifier = Modifier.fillMaxWidth().height(2.dp),
            )
        }
    }
}

@Composable
private fun AppToastDetail(
    data: AppToastData,
    onDismiss: () -> Unit,
) {
    val clipboard = LocalClipboardManager.current
    Column(Modifier.fillMaxSize().padding(24.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                data.title,
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.headlineSmall,
            )
            IconButton(onClick = onDismiss) {
                Icon(Icons.Outlined.Close, contentDescription = "关闭")
            }
        }
        Spacer(Modifier.height(20.dp))
        SelectionContainer {
            Text(data.message, style = MaterialTheme.typography.bodyLarge)
        }
        Spacer(Modifier.weight(1f))
        Button(
            onClick = { clipboard.setText(AnnotatedString(data.message)) },
            modifier = Modifier.align(Alignment.End),
        ) {
            Icon(Icons.Outlined.ContentCopy, contentDescription = null, modifier = Modifier.size(18.dp))
            Spacer(Modifier.size(8.dp))
            Text("一键复制")
        }
    }
}

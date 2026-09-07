package com.example.kotlindesign.widgets

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Check
import androidx.compose.material.icons.outlined.RestartAlt
import androidx.compose.material.icons.outlined.RotateLeft
import androidx.compose.material.icons.outlined.RotateRight
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

@Immutable
data class AppImageViewerEditorStrings(
    val description: String,
    val rotateLeft: String,
    val rotateRight: String,
    val reset: String,
    val cropRatio: String,
    val freeRatio: String,
    val crop: String,
    val zoom: String,
    val brightness: String,
    val contrast: String,
    val saturation: String,
    val applyEdits: String,
)
@Immutable
data class AppImageEditState(
    val rotationQuarterTurns: Int = 0,
    val cropInset: Float = 0f,
    val cropAspectRatio: Float? = null,
    val zoom: Float = 1f,
    val brightness: Float = 0f,
    val contrast: Float = 1f,
    val saturation: Float = 1f,
) {
    init {
        require(cropInset in 0f..0.35f)
        require(cropAspectRatio == null || cropAspectRatio > 0f)
        require(zoom in 1f..4f)
        require(brightness in -1f..1f)
        require(contrast in 0f..2f)
        require(saturation in 0f..2f)
    }
}

@Composable
fun AppImageViewerEditor(
    state: AppImageEditState,
    strings: AppImageViewerEditorStrings,
    painter: Painter,
    onStateChanged: (AppImageEditState) -> Unit,
    modifier: Modifier = Modifier,
    title: String = "Image viewer",
    contentDescription: String? = null,
    onApply: ((AppImageEditState) -> Unit)? = null,
    onReset: (() -> Unit)? = null,
) {
    val ratio = state.cropAspectRatio ?: (4f / 3f)

    Surface(
        modifier = modifier.semantics {
            this.contentDescription = strings.description
        },
        shape = MaterialTheme.shapes.extraLarge,
        color = MaterialTheme.colorScheme.surfaceContainerLow,
    ) {
        Column {
            Row(
                modifier = Modifier.padding(start = 16.dp, top = 8.dp, end = 8.dp, bottom = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = title,
                    modifier = Modifier.weight(1f),
                    style = MaterialTheme.typography.titleMedium,
                )
                IconButton(
                    onClick = {
                        onStateChanged(state.copy(rotationQuarterTurns = state.rotationQuarterTurns - 1))
                    },
                ) {
                    Icon(Icons.Outlined.RotateLeft, contentDescription = strings.rotateLeft)
                }
                IconButton(
                    onClick = {
                        onStateChanged(state.copy(rotationQuarterTurns = state.rotationQuarterTurns + 1))
                    },
                ) {
                    Icon(Icons.Outlined.RotateRight, contentDescription = strings.rotateRight)
                }
                IconButton(onClick = { onReset?.invoke() }) {
                    Icon(Icons.Outlined.RestartAlt, contentDescription = strings.reset)
                }
            }

            BoxWithConstraints(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp)
                    .aspectRatio(ratio)
                    .background(MaterialTheme.colorScheme.inverseSurface),
            ) {
                val inset = (minOf(maxWidth.value, maxHeight.value) * state.cropInset).dp
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(inset)
                        .clip(RoundedCornerShape(4.dp))
                        .border(
                            width = 1.dp,
                            color = MaterialTheme.colorScheme.inverseOnSurface.copy(alpha = 0.72f),
                            shape = RoundedCornerShape(4.dp),
                        ),
                ) {
                    Image(
                        painter = painter,
                        contentDescription = contentDescription,
                        contentScale = ContentScale.Crop,
                        colorFilter = imageColorFilter(state),
                        modifier = Modifier
                            .fillMaxSize()
                            .graphicsLayer {
                                rotationZ = state.rotationQuarterTurns * 90f
                                scaleX = state.zoom
                                scaleY = state.zoom
                            },
                    )
                }
            }

            Column(
                modifier = Modifier.padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Text(strings.cropRatio, style = MaterialTheme.typography.labelLarge)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(
                        selected = state.cropAspectRatio == null,
                        onClick = { onStateChanged(state.copy(cropAspectRatio = null)) },
                        label = { Text(strings.freeRatio) },
                    )
                    FilterChip(
                        selected = state.cropAspectRatio == 1f,
                        onClick = { onStateChanged(state.copy(cropAspectRatio = 1f)) },
                        label = { Text("1:1") },
                    )
                    FilterChip(
                        selected = state.cropAspectRatio == 4f / 3f,
                        onClick = { onStateChanged(state.copy(cropAspectRatio = 4f / 3f)) },
                        label = { Text("4:3") },
                    )
                    FilterChip(
                        selected = state.cropAspectRatio == 16f / 9f,
                        onClick = { onStateChanged(state.copy(cropAspectRatio = 16f / 9f)) },
                        label = { Text("16:9") },
                    )
                }
                HorizontalDivider()
                AppImageEditSlider(
                    label = strings.crop,
                    value = state.cropInset,
                    range = 0f..0.35f,
                    valueText = "${(state.cropInset * 100).toInt()}%",
                    onValueChanged = { onStateChanged(state.copy(cropInset = it)) },
                )
                AppImageEditSlider(
                    label = strings.zoom,
                    value = state.zoom,
                    range = 1f..4f,
                    valueText = "${"%.1f".format(state.zoom)}×",
                    onValueChanged = { onStateChanged(state.copy(zoom = it)) },
                )
                AppImageEditSlider(
                    label = strings.brightness,
                    value = state.brightness,
                    range = -1f..1f,
                    valueText = "${(state.brightness * 100).toInt()}%",
                    onValueChanged = { onStateChanged(state.copy(brightness = it)) },
                )
                AppImageEditSlider(
                    label = strings.contrast,
                    value = state.contrast,
                    range = 0f..2f,
                    valueText = "${(state.contrast * 100).toInt()}%",
                    onValueChanged = { onStateChanged(state.copy(contrast = it)) },
                )
                AppImageEditSlider(
                    label = strings.saturation,
                    value = state.saturation,
                    range = 0f..2f,
                    valueText = "${(state.saturation * 100).toInt()}%",
                    onValueChanged = { onStateChanged(state.copy(saturation = it)) },
                )
                onApply?.let { apply ->
                    Row(modifier = Modifier.fillMaxWidth()) {
                        Spacer(Modifier.weight(1f))
                        FilledTonalButton(onClick = { apply(state) }) {
                            Icon(Icons.Outlined.Check, contentDescription = null)
                            Spacer(Modifier.width(8.dp))
                            Text(strings.applyEdits)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun AppImageEditSlider(
    label: String,
    value: Float,
    range: ClosedFloatingPointRange<Float>,
    valueText: String,
    onValueChanged: (Float) -> Unit,
) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(label, modifier = Modifier.width(88.dp))
        Slider(
            value = value,
            onValueChange = onValueChanged,
            valueRange = range,
            modifier = Modifier.weight(1f),
        )
        Text(valueText, modifier = Modifier.width(64.dp))
    }
}

private fun imageColorFilter(state: AppImageEditState): ColorFilter {
    val inverseSaturation = 1f - state.saturation
    val red = 0.213f * inverseSaturation
    val green = 0.715f * inverseSaturation
    val blue = 0.072f * inverseSaturation
    val offset = state.brightness * 255f + 128f * (1f - state.contrast)
    val matrix = floatArrayOf(
        (red + state.saturation) * state.contrast, green * state.contrast, blue * state.contrast, 0f, offset,
        red * state.contrast, (green + state.saturation) * state.contrast, blue * state.contrast, 0f, offset,
        red * state.contrast, green * state.contrast, (blue + state.saturation) * state.contrast, 0f, offset,
        0f, 0f, 0f, 1f, 0f,
    )
    return ColorFilter.colorMatrix(ColorMatrix(matrix))
}

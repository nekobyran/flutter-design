package com.example.kotlindesign.widgets

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Fullscreen
import androidx.compose.material.icons.outlined.Pause
import androidx.compose.material.icons.outlined.PlayArrow
import androidx.compose.material.icons.outlined.Speed
import androidx.compose.material.icons.outlined.Tune
import androidx.compose.material.icons.outlined.VolumeOff
import androidx.compose.material.icons.outlined.VolumeUp
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import kotlin.math.roundToLong

@Immutable
data class AppVideoPlayerStrings(
    val description: String,
    val play: String,
    val pause: String,
    val mute: String,
    val unmute: String,
    val fullscreen: String,
    val pictureAdjustments: String,
    val brightness: String,
    val contrast: String,
    val saturation: String,
)
@Immutable
data class AppVideoPlayerState(
    val positionMs: Long,
    val durationMs: Long,
    val playing: Boolean = false,
    val volume: Float = 1f,
    val muted: Boolean = false,
    val playbackSpeed: Float = 1f,
    val brightness: Float = 0f,
    val contrast: Float = 1f,
    val saturation: Float = 1f,
) {
    init {
        require(positionMs >= 0)
        require(durationMs >= 0)
        require(volume in 0f..1f)
        require(playbackSpeed in 0.25f..4f)
        require(brightness in -1f..1f)
        require(contrast in 0f..2f)
        require(saturation in 0f..2f)
    }
}

@Composable
fun AppVideoPlayer(
    state: AppVideoPlayerState,
    strings: AppVideoPlayerStrings,
    preview: @Composable BoxScope.() -> Unit,
    onPlayPause: () -> Unit,
    onSeek: (Long) -> Unit,
    onVolumeChanged: (Float) -> Unit,
    onMutedChanged: (Boolean) -> Unit,
    onPlaybackSpeedChanged: (Float) -> Unit,
    onBrightnessChanged: (Float) -> Unit,
    onContrastChanged: (Float) -> Unit,
    onSaturationChanged: (Float) -> Unit,
    modifier: Modifier = Modifier,
    title: String? = null,
    onFullscreen: (() -> Unit)? = null,
) {
    var speedMenuExpanded by remember { mutableStateOf(false) }
    var adjustmentsExpanded by remember { mutableStateOf(false) }
    val maxPosition = state.durationMs.coerceAtLeast(1L).toFloat()
    val position = state.positionMs.coerceIn(0L, state.durationMs.coerceAtLeast(0L)).toFloat()

    Surface(
        modifier = modifier.semantics { contentDescription = strings.description + (title?.let { ": $it" } ?: "") },
        shape = MaterialTheme.shapes.extraLarge,
        color = MaterialTheme.colorScheme.surfaceContainerLow,
    ) {
        Column {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(16f / 9f)
                    .background(Color.Black),
            ) {
                preview()
                FilledTonalIconButton(
                    onClick = onPlayPause,
                    modifier = Modifier.align(Alignment.Center),
                ) {
                    Icon(
                        imageVector = if (state.playing) Icons.Outlined.Pause else Icons.Outlined.PlayArrow,
                        contentDescription = if (state.playing) strings.pause else strings.play,
                    )
                }
                title?.let {
                    Text(
                        text = it,
                        modifier = Modifier
                            .align(Alignment.TopStart)
                            .padding(16.dp),
                        style = MaterialTheme.typography.titleMedium,
                        color = Color.White,
                    )
                }
            }

            Column(Modifier.padding(horizontal = 16.dp, vertical = 12.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(formatDuration(state.positionMs))
                    Slider(
                        value = position,
                        onValueChange = { onSeek(it.roundToLong()) },
                        valueRange = 0f..maxPosition,
                        enabled = state.durationMs > 0,
                        modifier = Modifier.weight(1f),
                    )
                    Text(formatDuration(state.durationMs))
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    FilledTonalIconButton(onClick = onPlayPause) {
                        Icon(
                            imageVector = if (state.playing) Icons.Outlined.Pause else Icons.Outlined.PlayArrow,
                            contentDescription = if (state.playing) strings.pause else strings.play,
                        )
                    }
                    IconButton(onClick = { onMutedChanged(!state.muted) }) {
                        Icon(
                            imageVector = if (state.muted || state.volume == 0f) Icons.Outlined.VolumeOff else Icons.Outlined.VolumeUp,
                            contentDescription = if (state.muted) strings.unmute else strings.mute,
                        )
                    }
                    Slider(
                        value = state.volume,
                        onValueChange = onVolumeChanged,
                        modifier = Modifier.width(132.dp),
                    )
                    Box {
                        TextButton(onClick = { speedMenuExpanded = true }) {
                            Icon(Icons.Outlined.Speed, contentDescription = null)
                            Spacer(Modifier.width(6.dp))
                            Text("${state.playbackSpeed}×")
                        }
                        DropdownMenu(
                            expanded = speedMenuExpanded,
                            onDismissRequest = { speedMenuExpanded = false },
                        ) {
                            listOf(0.5f, 0.75f, 1f, 1.25f, 1.5f, 2f).forEach { speed ->
                                DropdownMenuItem(
                                    text = { Text("$speed×") },
                                    onClick = {
                                        speedMenuExpanded = false
                                        onPlaybackSpeedChanged(speed)
                                    },
                                )
                            }
                        }
                    }
                    Spacer(Modifier.weight(1f))
                    onFullscreen?.let {
                        IconButton(onClick = it) {
                            Icon(Icons.Outlined.Fullscreen, contentDescription = strings.fullscreen)
                        }
                    }
                }

                TextButton(onClick = { adjustmentsExpanded = !adjustmentsExpanded }) {
                    Icon(Icons.Outlined.Tune, contentDescription = null)
                    Spacer(Modifier.width(6.dp))
                    Text(strings.pictureAdjustments)
                }
                if (adjustmentsExpanded) {
                    HorizontalDivider()
                    AppVideoAdjustmentSlider(
                        label = strings.brightness,
                        value = state.brightness,
                        range = -1f..1f,
                        onValueChanged = onBrightnessChanged,
                    )
                    AppVideoAdjustmentSlider(
                        label = strings.contrast,
                        value = state.contrast,
                        range = 0f..2f,
                        onValueChanged = onContrastChanged,
                    )
                    AppVideoAdjustmentSlider(
                        label = strings.saturation,
                        value = state.saturation,
                        range = 0f..2f,
                        onValueChanged = onSaturationChanged,
                    )
                }
            }
        }
    }
}

@Composable
private fun AppVideoAdjustmentSlider(
    label: String,
    value: Float,
    range: ClosedFloatingPointRange<Float>,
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
        Text("${(value * 100).toInt()}%", modifier = Modifier.width(56.dp))
    }
}

private fun formatDuration(milliseconds: Long): String {
    val totalSeconds = (milliseconds.coerceAtLeast(0) / 1000).coerceAtMost(359_999)
    val hours = totalSeconds / 3600
    val minutes = (totalSeconds % 3600) / 60
    val seconds = totalSeconds % 60
    return if (hours > 0) {
        "%d:%02d:%02d".format(hours, minutes, seconds)
    } else {
        "%d:%02d".format(minutes, seconds)
    }
}

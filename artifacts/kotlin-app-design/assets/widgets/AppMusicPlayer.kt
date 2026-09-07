package com.example.kotlindesign.widgets

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Pause
import androidx.compose.material.icons.outlined.PlayArrow
import androidx.compose.material.icons.outlined.QueueMusic
import androidx.compose.material.icons.outlined.Repeat
import androidx.compose.material.icons.outlined.RepeatOne
import androidx.compose.material.icons.outlined.Shuffle
import androidx.compose.material.icons.outlined.SkipNext
import androidx.compose.material.icons.outlined.SkipPrevious
import androidx.compose.material.icons.outlined.VolumeDown
import androidx.compose.material.icons.outlined.VolumeUp
import androidx.compose.material3.FilledIconButton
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
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import kotlin.math.roundToLong

@Immutable
data class AppMusicPlayerStrings(
    val description: String,
    val play: String,
    val pause: String,
    val shuffle: String,
    val previous: String,
    val next: String,
    val repeat: String,
    val playlist: String,
)
enum class AppMusicRepeatMode { Off, All, One }

@Immutable
data class AppMusicPlayerState(
    val title: String,
    val artist: String,
    val positionMs: Long,
    val durationMs: Long,
    val playing: Boolean = false,
    val volume: Float = 1f,
    val shuffle: Boolean = false,
    val repeatMode: AppMusicRepeatMode = AppMusicRepeatMode.Off,
) {
    init {
        require(positionMs >= 0)
        require(durationMs >= 0)
        require(volume in 0f..1f)
    }
}

@Composable
fun AppMusicPlayer(
    state: AppMusicPlayerState,
    strings: AppMusicPlayerStrings,
    cover: @Composable BoxScope.() -> Unit,
    onPlayPause: () -> Unit,
    onPrevious: () -> Unit,
    onNext: () -> Unit,
    onSeek: (Long) -> Unit,
    onVolumeChanged: (Float) -> Unit,
    onShuffleChanged: (Boolean) -> Unit,
    onRepeatModeChanged: (AppMusicRepeatMode) -> Unit,
    modifier: Modifier = Modifier,
    onPlaylist: (() -> Unit)? = null,
) {
    Surface(
        modifier = modifier.semantics {
            contentDescription = "${strings.description}: ${state.title}, ${state.artist}"
        },
        shape = MaterialTheme.shapes.extraLarge,
        color = MaterialTheme.colorScheme.surfaceContainerLow,
    ) {
        BoxWithConstraints(Modifier.padding(18.dp)) {
            val horizontal = maxWidth >= 680.dp
            if (horizontal) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .width(220.dp)
                            .aspectRatio(1f)
                            .clip(RoundedCornerShape(16.dp)),
                        content = cover,
                    )
                    Spacer(Modifier.width(24.dp))
                    AppMusicPlayerControls(
                        state = state,
                        strings = strings,
                        onPlayPause = onPlayPause,
                        onPrevious = onPrevious,
                        onNext = onNext,
                        onSeek = onSeek,
                        onVolumeChanged = onVolumeChanged,
                        onShuffleChanged = onShuffleChanged,
                        onRepeatModeChanged = onRepeatModeChanged,
                        onPlaylist = onPlaylist,
                        modifier = Modifier.weight(1f),
                    )
                }
            } else {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth(0.74f)
                            .aspectRatio(1f)
                            .clip(RoundedCornerShape(16.dp)),
                        content = cover,
                    )
                    AppMusicPlayerControls(
                        state = state,
                        strings = strings,
                        onPlayPause = onPlayPause,
                        onPrevious = onPrevious,
                        onNext = onNext,
                        onSeek = onSeek,
                        onVolumeChanged = onVolumeChanged,
                        onShuffleChanged = onShuffleChanged,
                        onRepeatModeChanged = onRepeatModeChanged,
                        onPlaylist = onPlaylist,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 18.dp),
                    )
                }
            }
        }
    }
}

@Composable
private fun AppMusicPlayerControls(
    state: AppMusicPlayerState,
    strings: AppMusicPlayerStrings,
    onPlayPause: () -> Unit,
    onPrevious: () -> Unit,
    onNext: () -> Unit,
    onSeek: (Long) -> Unit,
    onVolumeChanged: (Float) -> Unit,
    onShuffleChanged: (Boolean) -> Unit,
    onRepeatModeChanged: (AppMusicRepeatMode) -> Unit,
    onPlaylist: (() -> Unit)?,
    modifier: Modifier = Modifier,
) {
    val maxPosition = state.durationMs.coerceAtLeast(1L).toFloat()
    val position = state.positionMs.coerceIn(0L, state.durationMs.coerceAtLeast(0L)).toFloat()

    Column(modifier) {
        Text(
            text = state.title,
            style = MaterialTheme.typography.headlineSmall,
            maxLines = 1,
        )
        Text(
            text = state.artist,
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            maxLines = 1,
        )
        Slider(
            value = position,
            onValueChange = { onSeek(it.roundToLong()) },
            valueRange = 0f..maxPosition,
            enabled = state.durationMs > 0,
            modifier = Modifier.fillMaxWidth(),
        )
        Row(Modifier.fillMaxWidth()) {
            Text(formatMusicDuration(state.positionMs))
            Spacer(Modifier.weight(1f))
            Text(formatMusicDuration(state.durationMs))
        }
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            IconButton(onClick = { onShuffleChanged(!state.shuffle) }) {
                Icon(
                    Icons.Outlined.Shuffle,
                    contentDescription = strings.shuffle,
                    tint = if (state.shuffle) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            IconButton(onClick = onPrevious) {
                Icon(Icons.Outlined.SkipPrevious, contentDescription = strings.previous)
            }
            FilledIconButton(onClick = onPlayPause) {
                Icon(
                    imageVector = if (state.playing) Icons.Outlined.Pause else Icons.Outlined.PlayArrow,
                    contentDescription = if (state.playing) strings.pause else strings.play,
                )
            }
            IconButton(onClick = onNext) {
                Icon(Icons.Outlined.SkipNext, contentDescription = strings.next)
            }
            IconButton(
                onClick = {
                    onRepeatModeChanged(
                        when (state.repeatMode) {
                            AppMusicRepeatMode.Off -> AppMusicRepeatMode.All
                            AppMusicRepeatMode.All -> AppMusicRepeatMode.One
                            AppMusicRepeatMode.One -> AppMusicRepeatMode.Off
                        },
                    )
                },
            ) {
                Icon(
                    imageVector = if (state.repeatMode == AppMusicRepeatMode.One) Icons.Outlined.RepeatOne else Icons.Outlined.Repeat,
                    contentDescription = strings.repeat,
                    tint = if (state.repeatMode == AppMusicRepeatMode.Off) {
                        MaterialTheme.colorScheme.onSurfaceVariant
                    } else {
                        MaterialTheme.colorScheme.primary
                    },
                )
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Outlined.VolumeDown, contentDescription = null)
            Slider(
                value = state.volume,
                onValueChange = onVolumeChanged,
                modifier = Modifier.weight(1f),
            )
            Icon(Icons.Outlined.VolumeUp, contentDescription = null)
            onPlaylist?.let {
                IconButton(onClick = it) {
                    Icon(Icons.Outlined.QueueMusic, contentDescription = strings.playlist)
                }
            }
        }
    }
}

private fun formatMusicDuration(milliseconds: Long): String {
    val totalSeconds = (milliseconds.coerceAtLeast(0) / 1000).coerceAtMost(359_999)
    val minutes = totalSeconds / 60
    val seconds = totalSeconds % 60
    return "%d:%02d".format(minutes, seconds)
}

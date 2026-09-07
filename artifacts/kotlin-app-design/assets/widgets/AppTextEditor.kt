package com.example.kotlindesign.widgets

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Redo
import androidx.compose.material.icons.outlined.Save
import androidx.compose.material.icons.outlined.Undo
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

@Immutable
data class AppTextEditorStrings(
    val undo: String,
    val redo: String,
    val save: String,
    val placeholder: String,
    val readOnly: String,
    val editable: String,
)

@Composable
fun AppTextEditor(
    initialText: String,
    title: String,
    strings: AppTextEditorStrings,
    statusText: (Int, Int) -> String,
    modifier: Modifier = Modifier,
    readOnly: Boolean = false,
    maxHistory: Int = 100,
    onTextChanged: (String) -> Unit = {},
    onSave: ((String) -> Unit)? = null,
) {
    require(maxHistory > 0)
    var text by remember(initialText) { mutableStateOf(initialText) }
    var undo by remember(initialText) { mutableStateOf(emptyList<String>()) }
    var redo by remember(initialText) { mutableStateOf(emptyList<String>()) }

    fun replaceFromHistory(value: String) {
        text = value
        onTextChanged(value)
    }

    Surface(
        modifier = modifier.semantics { contentDescription = title },
        shape = MaterialTheme.shapes.extraLarge,
        color = MaterialTheme.colorScheme.surfaceContainerLow,
    ) {
        Column {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(start = 16.dp, top = 8.dp, end = 8.dp, bottom = 8.dp),
            ) {
                Text(
                    text = title,
                    modifier = Modifier.weight(1f),
                    style = MaterialTheme.typography.titleMedium,
                )
                IconButton(
                    enabled = undo.isNotEmpty() && !readOnly,
                    onClick = {
                        val previous = undo.last()
                        undo = undo.dropLast(1)
                        redo = (redo + text).takeLast(maxHistory)
                        replaceFromHistory(previous)
                    },
                ) {
                    Icon(Icons.Outlined.Undo, contentDescription = strings.undo)
                }
                IconButton(
                    enabled = redo.isNotEmpty() && !readOnly,
                    onClick = {
                        val next = redo.last()
                        redo = redo.dropLast(1)
                        undo = (undo + text).takeLast(maxHistory)
                        replaceFromHistory(next)
                    },
                ) {
                    Icon(Icons.Outlined.Redo, contentDescription = strings.redo)
                }
                onSave?.let { save ->
                    IconButton(onClick = { save(text) }) {
                        Icon(Icons.Outlined.Save, contentDescription = strings.save)
                    }
                }
            }
            HorizontalDivider()
            OutlinedTextField(
                value = text,
                onValueChange = { value ->
                    if (value != text && !readOnly) {
                        undo = (undo + text).takeLast(maxHistory)
                        redo = emptyList()
                        text = value
                        onTextChanged(value)
                    }
                },
                readOnly = readOnly,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(360.dp)
                    .padding(16.dp),
                textStyle = MaterialTheme.typography.bodyMedium,
                placeholder = { Text(strings.placeholder) },
                maxLines = Int.MAX_VALUE,
            )
            HorizontalDivider()
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 10.dp),
            ) {
                Text(
                    text = if (readOnly) strings.readOnly else strings.editable,
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Spacer(Modifier.weight(1f))
                val lines = if (text.isEmpty()) 1 else text.count { it == '\n' } + 1
                Text(
                    text = statusText(lines, text.length),
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

package com.example.kotlindesign.widgets

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ListItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/**
 * Application-owned file picker. Compose renders the complete chooser and the
 * implementation enumerates only filesystem locations the app can already access.
 * It never launches SAF/OpenDocument or another system picker.
 */
@Composable
fun AppFilePickerButton(
    label: String,
    onFileSelected: (File) -> Unit,
    modifier: Modifier = Modifier,
    initialDirectory: File? = null,
    allowedExtensions: Set<String> = emptySet(),
    enabled: Boolean = true,
) {
    val context = LocalContext.current
    var showPicker by remember { mutableStateOf(false) }

    OutlinedButton(
        onClick = { showPicker = true },
        modifier = modifier,
        enabled = enabled,
    ) {
        Text(label)
    }

    if (showPicker) {
        AppFilePickerDialog(
            initialDirectory = initialDirectory ?: context.filesDir,
            allowedExtensions = allowedExtensions,
            onDismiss = { showPicker = false },
            onFileSelected = {
                showPicker = false
                onFileSelected(it)
            },
        )
    }
}

@Composable
fun AppFilePickerDialog(
    initialDirectory: File,
    allowedExtensions: Set<String> = emptySet(),
    onDismiss: () -> Unit,
    onFileSelected: (File) -> Unit,
) {
    var currentDirectory by remember(initialDirectory) { mutableStateOf(initialDirectory) }
    var entries by remember { mutableStateOf<List<File>>(emptyList()) }
    var selectedFile by remember { mutableStateOf<File?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }

    LaunchedEffect(currentDirectory, allowedExtensions) {
        loading = true
        selectedFile = null
        val result = withContext(Dispatchers.IO) {
            runCatching {
                currentDirectory.listFiles()
                    ?.asSequence()
                    ?.filter { file ->
                        file.isDirectory || allowedExtensions.isEmpty() ||
                            allowedExtensions.any { extension ->
                                file.name.endsWith(
                                    if (extension.startsWith('.')) extension else ".$extension",
                                    ignoreCase = true,
                                )
                            }
                    }
                    ?.sortedWith(compareBy<File>({ !it.isDirectory }, { it.name.lowercase() }))
                    ?.toList()
                    ?: emptyList()
            }
        }
        result.onSuccess {
            entries = it
            error = null
        }.onFailure {
            entries = emptyList()
            error = it.message ?: it::class.java.simpleName
        }
        loading = false
    }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("选择文件") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    TextButton(
                        onClick = {
                            currentDirectory.parentFile?.let { currentDirectory = it }
                        },
                        enabled = currentDirectory.parentFile != null,
                    ) {
                        Text("上一级")
                    }
                    Text(
                        currentDirectory.path,
                        modifier = Modifier.weight(1f),
                    )
                }

                when {
                    loading -> CircularProgressIndicator()
                    error != null -> Text("当前目录不可访问：$error")
                    entries.isEmpty() -> Text("此位置没有可显示的文件")
                    else -> LazyColumn(modifier = Modifier.heightIn(max = 460.dp)) {
                        items(entries, key = { it.absolutePath }) { file ->
                            ListItem(
                                headlineContent = { Text(file.name) },
                                supportingContent = {
                                    Text(if (file.isDirectory) "文件夹" else "${file.length()} B")
                                },
                                modifier = Modifier.clickable {
                                    if (file.isDirectory) {
                                        currentDirectory = file
                                    } else {
                                        selectedFile = file
                                    }
                                },
                            )
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = { selectedFile?.let(onFileSelected) },
                enabled = selectedFile != null,
            ) {
                Text("选择")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("取消")
            }
        },
    )
}

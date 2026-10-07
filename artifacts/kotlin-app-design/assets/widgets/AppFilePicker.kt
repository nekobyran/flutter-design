package com.example.kotlindesign.widgets

import android.content.Context
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.Folder
import androidx.compose.material.icons.outlined.FolderOpen
import androidx.compose.material.icons.automirrored.outlined.InsertDriveFile
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Storage
import androidx.compose.material.icons.outlined.ArrowUpward
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File

/** A content filter matching FlutterDesign AppFileFilter semantics. */
data class AppFileFilter(
    val label: String,
    val extensions: Set<String> = emptySet(),
) {
    fun accepts(file: File): Boolean {
        if (file.isDirectory || extensions.isEmpty()) return true
        val lower = file.name.lowercase()
        return extensions.any { extension ->
            val normalized = if (extension.startsWith('.')) extension else ".$extension"
            lower.endsWith(normalized.lowercase())
        }
    }
}

private fun appAccessibleRoots(context: Context): List<File> = buildList {
    add(context.filesDir)
    add(context.cacheDir)
    context.getExternalFilesDir(null)?.let(::add)
}.distinctBy { it.absolutePath }

/**
 * Application-owned file picker matching FlutterDesign's self-drawn chooser.
 * It never launches SAF/OpenDocument or a system picker. java.io.File only
 * enumerates locations the application can already access.
 */
@Composable
fun AppFilePickerButton(
    label: String,
    onFileSelected: (File) -> Unit,
    modifier: Modifier = Modifier,
    value: File? = null,
    initialDirectory: File? = null,
    filters: List<AppFileFilter> = emptyList(),
    enabled: Boolean = true,
    emptyLabel: String = "未选择文件",
) {
    val context = LocalContext.current
    var showPicker by remember { mutableStateOf(false) }

    OutlinedButton(
        onClick = { showPicker = true },
        modifier = modifier.heightIn(min = 56.dp),
        enabled = enabled,
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
    ) {
        Icon(Icons.Outlined.FolderOpen, contentDescription = null, modifier = Modifier.size(20.dp))
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f), horizontalAlignment = Alignment.Start) {
            Text(label, style = MaterialTheme.typography.labelLarge)
            Spacer(Modifier.height(2.dp))
            Text(
                value?.name ?: emptyLabel,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        Spacer(Modifier.width(8.dp))
        Icon(Icons.Outlined.ChevronRight, contentDescription = null)
    }

    if (showPicker) {
        AppFilePickerDialog(
            initialDirectory = initialDirectory ?: context.filesDir,
            roots = appAccessibleRoots(context),
            filters = filters,
            title = label,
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
    roots: List<File> = emptyList(),
    filters: List<AppFileFilter> = emptyList(),
    title: String = "选择文件",
    cancelLabel: String = "取消",
    selectLabel: String = "选择",
    onDismiss: () -> Unit,
    onFileSelected: (File) -> Unit,
) {
    var currentDirectory by remember(initialDirectory) { mutableStateOf(initialDirectory) }
    var entries by remember { mutableStateOf<List<File>>(emptyList()) }
    var selectedFile by remember { mutableStateOf<File?>(null) }
    var loading by remember { mutableStateOf(true) }
    var error by remember { mutableStateOf<String?>(null) }
    var filterIndex by remember { mutableIntStateOf(0) }

    LaunchedEffect(currentDirectory) {
        loading = true
        selectedFile = null
        val result = withContext(Dispatchers.IO) {
            runCatching {
                currentDirectory.listFiles()
                    ?.sortedWith(compareBy<File>({ !it.isDirectory }, { it.name.lowercase() }))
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

    val configuration = LocalConfiguration.current
    val compact = configuration.screenWidthDp < 720 || configuration.screenHeightDp < 620
    val dialogWidth = (configuration.screenWidthDp - 48).coerceAtMost(900).coerceAtLeast(280).dp
    val dialogHeight = (configuration.screenHeightDp - 48).coerceAtMost(640).coerceAtLeast(360).dp
    val visibleEntries = remember(entries, filters, filterIndex) {
        if (filters.isEmpty()) entries else entries.filter(filters[filterIndex]::accepts)
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(
            dismissOnBackPress = true,
            dismissOnClickOutside = false,
            usePlatformDefaultWidth = false,
        ),
    ) {
        Surface(
            modifier = if (compact) {
                Modifier.fillMaxSize()
            } else {
                Modifier.size(width = dialogWidth, height = dialogHeight)
            },
            color = MaterialTheme.colorScheme.surface,
            shape = if (compact) MaterialTheme.shapes.extraSmall else MaterialTheme.shapes.extraLarge,
        ) {
            Column(Modifier.fillMaxSize().safeDrawingPadding()) {
                Row(
                    modifier = Modifier.fillMaxWidth().height(64.dp).padding(start = 20.dp, end = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(Icons.Outlined.FolderOpen, contentDescription = null)
                    Spacer(Modifier.width(12.dp))
                    Text(title, modifier = Modifier.weight(1f), style = MaterialTheme.typography.titleLarge)
                    IconButton(onClick = onDismiss) {
                        Icon(Icons.Outlined.Close, contentDescription = cancelLabel)
                    }
                }
                HorizontalDivider()
                FilePickerToolbar(
                    currentDirectory = currentDirectory,
                    roots = roots,
                    filters = filters,
                    filterIndex = filterIndex,
                    onFilterChanged = {
                        filterIndex = it
                        if (selectedFile != null && !filters[it].accepts(selectedFile!!)) selectedFile = null
                    },
                    onUp = { currentDirectory.parentFile?.let { currentDirectory = it } },
                    onRefresh = { currentDirectory = File(currentDirectory.absolutePath) },
                    onRootSelected = { currentDirectory = it },
                )
                HorizontalDivider()
                Row(Modifier.weight(1f).fillMaxWidth()) {
                    if (!compact) {
                        LazyColumn(Modifier.width(210.dp).fillMaxHeight(), contentPadding = PaddingValues(vertical = 8.dp)) {
                            item {
                                Text(
                                    "位置",
                                    modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
                                    style = MaterialTheme.typography.labelLarge,
                                )
                            }
                            items(roots, key = { it.absolutePath }) { root ->
                                ListItem(
                                    headlineContent = {
                                        Text(root.path, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                    },
                                    leadingContent = { Icon(Icons.Outlined.Storage, contentDescription = null) },
                                    modifier = Modifier.clickable { currentDirectory = root },
                                    colors = ListItemDefaults.colors(
                                        containerColor = if (root.absolutePath == currentDirectory.absolutePath) {
                                            MaterialTheme.colorScheme.secondaryContainer
                                        } else {
                                            Color.Transparent
                                        },
                                    ),
                                )
                            }
                        }
                        androidx.compose.material3.VerticalDivider()
                    }
                    Box(Modifier.weight(1f).fillMaxHeight(), contentAlignment = Alignment.Center) {
                        when {
                            loading -> CircularProgressIndicator()
                            error != null -> Column(
                                modifier = Modifier.padding(24.dp),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(8.dp),
                            ) {
                                Text("当前目录不可访问")
                                Text(
                                    error!!,
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                                roots.forEach { root ->
                                    OutlinedButton(onClick = { currentDirectory = root }) { Text(root.path) }
                                }
                            }
                            visibleEntries.isEmpty() -> Text("此位置没有可显示的文件")
                            else -> LazyColumn(Modifier.fillMaxSize()) {
                                items(visibleEntries, key = { it.absolutePath }) { file ->
                                    val selected = selectedFile?.absolutePath == file.absolutePath
                                    ListItem(
                                        headlineContent = { Text(file.name, maxLines = 1, overflow = TextOverflow.Ellipsis) },
                                        supportingContent = {
                                            Text(if (file.isDirectory) "文件夹" else "${file.length()} B")
                                        },
                                        leadingContent = {
                                            Icon(
                                                if (file.isDirectory) Icons.Outlined.Folder else Icons.AutoMirrored.Outlined.InsertDriveFile,
                                                contentDescription = null,
                                            )
                                        },
                                        trailingContent = if (file.isDirectory) {
                                            { Icon(Icons.Outlined.ChevronRight, contentDescription = null) }
                                        } else {
                                            null
                                        },
                                        colors = ListItemDefaults.colors(
                                            containerColor = if (selected) {
                                                MaterialTheme.colorScheme.secondaryContainer
                                            } else {
                                                Color.Transparent
                                            },
                                        ),
                                        modifier = Modifier.clickable {
                                            if (file.isDirectory) currentDirectory = file else selectedFile = file
                                        },
                                    )
                                }
                            }
                        }
                    }
                }
                HorizontalDivider()
                Row(
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp),
                    horizontalArrangement = Arrangement.End,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    TextButton(onClick = onDismiss) { Text(cancelLabel) }
                    Button(
                        onClick = { selectedFile?.let(onFileSelected) },
                        enabled = selectedFile != null,
                    ) { Text(selectLabel) }
                }
            }
        }
    }
}

@Composable
private fun FilePickerToolbar(
    currentDirectory: File,
    roots: List<File>,
    filters: List<AppFileFilter>,
    filterIndex: Int,
    onFilterChanged: (Int) -> Unit,
    onUp: () -> Unit,
    onRefresh: () -> Unit,
    onRootSelected: (File) -> Unit,
) {
    var filterMenuOpen by remember { mutableStateOf(false) }
    var rootsMenuOpen by remember { mutableStateOf(false) }
    Row(
        modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconButton(onClick = onUp, enabled = currentDirectory.parentFile != null) {
            Icon(Icons.Outlined.ArrowUpward, contentDescription = "上一级")
        }
        IconButton(onClick = onRefresh) {
            Icon(Icons.Outlined.Refresh, contentDescription = "刷新")
        }
        Spacer(Modifier.width(8.dp))
        Surface(
            modifier = Modifier.weight(1f).heightIn(min = 40.dp),
            color = MaterialTheme.colorScheme.surfaceContainerLow,
            shape = MaterialTheme.shapes.small,
        ) {
            Text(
                currentDirectory.path,
                modifier = Modifier.padding(horizontal = 12.dp, vertical = 9.dp),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = MaterialTheme.typography.bodyMedium,
            )
        }
        if (roots.isNotEmpty()) {
            Spacer(Modifier.width(8.dp))
            AppAnchoredDropdown(
                expanded = rootsMenuOpen,
                onDismissRequest = { rootsMenuOpen = false },
                items = roots,
                selectedIndex = roots.indexOfFirst { it.absolutePath == currentDirectory.absolutePath }.coerceAtLeast(0),
                onItemSelected = { root ->
                    rootsMenuOpen = false
                    onRootSelected(root)
                },
                itemLeadingIcon = { Icon(Icons.Outlined.Folder, contentDescription = null) },
                itemLabel = { root ->
                    Text(root.path, maxLines = 1, overflow = TextOverflow.Ellipsis)
                },
                trigger = {
                    AppAnchoredDropdownTriggerCard(
                        label = "位置",
                        expanded = rootsMenuOpen,
                        onClick = { rootsMenuOpen = true },
                        modifier = Modifier.width(180.dp),
                        leadingIcon = {
                            Icon(
                                Icons.Outlined.Storage,
                                contentDescription = null,
                                modifier = Modifier.size(18.dp),
                            )
                        },
                    )
                },
            )
        }
        if (filters.isNotEmpty()) {
            Spacer(Modifier.width(8.dp))
            AppAnchoredDropdown(
                expanded = filterMenuOpen,
                onDismissRequest = { filterMenuOpen = false },
                items = filters,
                selectedIndex = filterIndex,
                onItemSelected = { filter ->
                    filterMenuOpen = false
                    onFilterChanged(filters.indexOf(filter))
                },
                itemLabel = { filter ->
                    Text(filter.label)
                },
                trigger = {
                    AppAnchoredDropdownTriggerCard(
                        label = filters[filterIndex].label,
                        expanded = filterMenuOpen,
                        onClick = { filterMenuOpen = true },
                    )
                },
            )
        }
    }
}

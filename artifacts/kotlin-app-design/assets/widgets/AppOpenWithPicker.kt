package com.example.kotlindesign.widgets

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Apps
import androidx.compose.material.icons.outlined.ChevronRight
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.automirrored.outlined.InsertDriveFile
import androidx.compose.material.icons.automirrored.outlined.OpenInNew
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlin.math.roundToInt
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** A concrete Android activity that can open a supplied content URI. */
data class AppOpenWithHandler(
    val component: ComponentName,
    val label: String,
    val packageName: String,
    val icon: ImageBitmap? = null,
)

/**
 * Android platform adapter for FlutterDesign's application-owned "more ways to open" contract.
 * PackageManager only enumerates candidate handlers; the system chooser is never invoked.
 */
class AppOpenWithRegistry(private val context: Context) {
    private val packageManager: PackageManager = context.packageManager

    suspend fun queryHandlers(uri: Uri, mimeType: String): List<AppOpenWithHandler> =
        withContext(Dispatchers.IO) {
            val intent = createViewIntent(uri, mimeType)
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    intent,
                    PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
            }
            val iconSize = (40 * context.resources.displayMetrics.density)
                .roundToInt()
                .coerceAtLeast(40)
            val handlers = LinkedHashMap<ComponentName, AppOpenWithHandler>()
            for (resolveInfo in resolved) {
                val activityInfo = resolveInfo.activityInfo ?: continue
                val component = ComponentName(activityInfo.packageName, activityInfo.name)
                val label = resolveInfo.loadLabel(packageManager).toString().trim()
                    .ifEmpty { activityInfo.packageName }
                handlers.putIfAbsent(
                    component,
                    AppOpenWithHandler(
                        component = component,
                        label = label,
                        packageName = activityInfo.packageName,
                        icon = loadIcon(resolveInfo, iconSize),
                    ),
                )
            }
            handlers.values.toList()
        }

    private fun loadIcon(resolveInfo: ResolveInfo, size: Int): ImageBitmap? {
        val source = resolveInfo.loadIcon(packageManager) ?: return null
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        source.setBounds(0, 0, size, size)
        source.draw(Canvas(bitmap))
        return bitmap.asImageBitmap()
    }

    fun openWith(uri: Uri, mimeType: String, handler: AppOpenWithHandler) {
        val intent = createViewIntent(uri, mimeType).setComponent(handler.component)
        if (context !is Activity) intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    private fun createViewIntent(uri: Uri, mimeType: String): Intent =
        Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, mimeType)
            .addCategory(Intent.CATEGORY_DEFAULT)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
}

/** FlutterDesign-equivalent app-owned handler chooser. */
@Composable
fun AppMoreWaysToOpenButton(
    uri: Uri,
    mimeType: String,
    label: String = "更多方式打开",
    dialogTitle: String = label,
    filePath: String = uri.toString(),
    fileName: String = appOpenWithFileNameFromPath(filePath),
    emptyLabel: String = "没有找到可打开此文件的应用",
    cancelLabel: String = "取消",
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    registry: AppOpenWithRegistry? = null,
    onOpened: ((AppOpenWithHandler) -> Unit)? = null,
) {
    val context = LocalContext.current
    val resolvedRegistry = remember(context, registry) { registry ?: AppOpenWithRegistry(context) }
    val scope = rememberCoroutineScope()
    var loading by remember { mutableStateOf(false) }
    var showDialog by remember { mutableStateOf(false) }
    var handlers by remember { mutableStateOf<List<AppOpenWithHandler>>(emptyList()) }

    OutlinedButton(
        onClick = {
            if (!loading) {
                loading = true
                scope.launch {
                    handlers = resolvedRegistry.queryHandlers(uri, mimeType)
                    loading = false
                    showDialog = true
                }
            }
        },
        modifier = modifier,
        enabled = enabled && !loading,
    ) {
        if (loading) {
            Box(Modifier.size(18.dp), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(strokeWidth = 2.dp)
            }
        } else {
            Icon(Icons.Outlined.Apps, contentDescription = null)
        }
        Spacer(Modifier.size(8.dp))
        Text(label)
    }

    if (showDialog) {
        AppMoreWaysToOpenDialog(
            handlers = handlers,
            title = dialogTitle,
            fileName = fileName,
            filePath = filePath,
            emptyLabel = emptyLabel,
            cancelLabel = cancelLabel,
            onDismiss = { showDialog = false },
            onSelected = { handler ->
                showDialog = false
                resolvedRegistry.openWith(uri, mimeType, handler)
                onOpened?.invoke(handler)
            },
        )
    }
}

@Composable
fun AppMoreWaysToOpenDialog(
    handlers: List<AppOpenWithHandler>,
    fileName: String,
    filePath: String,
    title: String = "更多方式打开",
    emptyLabel: String = "没有找到可打开此文件的应用",
    cancelLabel: String = "取消",
    onDismiss: () -> Unit,
    onSelected: (AppOpenWithHandler) -> Unit,
) {
    val configuration = LocalConfiguration.current
    val compact = configuration.screenWidthDp < 620 || configuration.screenHeightDp < 560
    Dialog(
        onDismissRequest = {},
        properties = DialogProperties(
            dismissOnBackPress = true,
            dismissOnClickOutside = false,
            usePlatformDefaultWidth = false,
        ),
    ) {
        Surface(
            modifier = if (compact) Modifier.fillMaxSize() else Modifier.size(560.dp),
            color = androidx.compose.material3.MaterialTheme.colorScheme.surface,
            shape = if (compact) androidx.compose.foundation.shape.RoundedCornerShape(0.dp)
            else androidx.compose.material3.MaterialTheme.shapes.extraLarge,
        ) {
            Column(Modifier.fillMaxSize().safeDrawingPadding()) {
                Row(
                    modifier = Modifier.fillMaxWidth().height(64.dp).padding(start = 20.dp, end = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(Icons.Outlined.Apps, contentDescription = null)
                    Spacer(Modifier.size(12.dp))
                    Text(
                        title,
                        modifier = Modifier.weight(1f),
                        style = androidx.compose.material3.MaterialTheme.typography.titleLarge,
                    )
                    IconButton(onClick = onDismiss) {
                        Icon(Icons.Outlined.Close, contentDescription = cancelLabel)
                    }
                }
                Row(
                    modifier = Modifier.fillMaxWidth().padding(start = 20.dp, top = 8.dp, end = 20.dp, bottom = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(
                        Icons.AutoMirrored.Outlined.InsertDriveFile,
                        contentDescription = null,
                        modifier = Modifier.size(20.dp),
                        tint = androidx.compose.material3.MaterialTheme.colorScheme.primary,
                    )
                    Spacer(Modifier.size(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text(
                            fileName,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            fontWeight = FontWeight.SemiBold,
                            style = androidx.compose.material3.MaterialTheme.typography.titleSmall,
                        )
                        Spacer(Modifier.size(2.dp))
                        Text(
                            filePath,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            color = androidx.compose.material3.MaterialTheme.colorScheme.onSurfaceVariant,
                            style = androidx.compose.material3.MaterialTheme.typography.bodySmall,
                        )
                    }
                }
                HorizontalDivider()
                if (handlers.isEmpty()) {
                    Box(Modifier.weight(1f).fillMaxWidth().padding(24.dp), contentAlignment = Alignment.Center) {
                        Text(emptyLabel)
                    }
                } else {
                    LazyColumn(
                        modifier = Modifier.weight(1f).fillMaxWidth(),
                        contentPadding = androidx.compose.foundation.layout.PaddingValues(vertical = 8.dp),
                    ) {
                        itemsIndexed(
                            items = handlers,
                            key = { _, handler -> handler.component.flattenToShortString() },
                        ) { index, handler ->
                            ListItem(
                                headlineContent = { Text(handler.label) },
                                supportingContent = { Text(handler.packageName) },
                                leadingContent = {
                                    val icon = handler.icon
                                    if (icon != null) {
                                        Image(
                                            bitmap = icon,
                                            contentDescription = null,
                                            modifier = Modifier.size(40.dp),
                                        )
                                    } else {
                                        Surface(
                                            modifier = Modifier.size(40.dp),
                                            shape = androidx.compose.foundation.shape.CircleShape,
                                            color = androidx.compose.material3.MaterialTheme.colorScheme.secondaryContainer,
                                        ) {
                                            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                                Icon(Icons.AutoMirrored.Outlined.OpenInNew, contentDescription = null)
                                            }
                                        }
                                    }
                                },
                                trailingContent = { Icon(Icons.Outlined.ChevronRight, contentDescription = null) },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(68.dp)
                                    .clickable { onSelected(handler) },
                            )
                            if (index != handlers.lastIndex) HorizontalDivider()
                        }
                    }
                }
                HorizontalDivider()
                Row(
                    modifier = Modifier.fillMaxWidth().padding(start = 16.dp, top = 10.dp, end = 16.dp, bottom = 12.dp),
                    horizontalArrangement = Arrangement.End,
                ) {
                    TextButton(onClick = onDismiss) { Text(cancelLabel) }
                }
            }
        }
    }
}

private fun appOpenWithFileNameFromPath(filePath: String): String {
    val normalized = filePath.replace('\\', '/')
    val trimmed = if (normalized.endsWith('/') && normalized.length > 1) {
        normalized.substring(0, normalized.length - 1)
    } else {
        normalized
    }
    val index = trimmed.lastIndexOf('/')
    return if (index >= 0) trimmed.substring(index + 1) else trimmed
}

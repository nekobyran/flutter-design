package com.example.kotlindesign.widgets

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.compose.foundation.clickable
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
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** A concrete Android activity that can open a supplied content URI. */
data class AppOpenWithHandler(
    val component: ComponentName,
    val label: String,
    val packageName: String,
)

/**
 * Queries Android's package manager for visible ACTION_VIEW handlers and launches
 * the exact handler selected by the user.
 *
 * The host manifest must declare the package-visibility <queries> intents needed
 * for the MIME types it wants to enumerate on Android 11+.
 */
class AppOpenWithRegistry(private val context: Context) {
    private val packageManager: PackageManager = context.packageManager

    suspend fun queryHandlers(uri: Uri, mimeType: String): List<AppOpenWithHandler> =
        withContext(Dispatchers.IO) {
            val intent = createViewIntent(uri, mimeType)
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    intent,
                    PackageManager.ResolveInfoFlags.of(
                        PackageManager.MATCH_DEFAULT_ONLY.toLong(),
                    ),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.queryIntentActivities(
                    intent,
                    PackageManager.MATCH_DEFAULT_ONLY,
                )
            }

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
                    ),
                )
            }
            handlers.values.toList()
        }

    fun openWith(uri: Uri, mimeType: String, handler: AppOpenWithHandler) {
        val intent = createViewIntent(uri, mimeType)
            .setComponent(handler.component)
        if (context !is Activity) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    private fun createViewIntent(uri: Uri, mimeType: String): Intent =
        Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, mimeType)
            .addCategory(Intent.CATEGORY_DEFAULT)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
}

/**
 * Application-owned "more ways to open" UI. It enumerates system handlers but
 * renders the choice inside the app instead of delegating presentation to the
 * Android chooser.
 */
@Composable
fun AppMoreWaysToOpenButton(
    uri: Uri,
    mimeType: String,
    label: String,
    dialogTitle: String,
    emptyLabel: String,
    cancelLabel: String,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    registry: AppOpenWithRegistry? = null,
    onOpened: ((AppOpenWithHandler) -> Unit)? = null,
) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val resolvedRegistry = remember(context, registry) {
        registry ?: AppOpenWithRegistry(context)
    }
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
            CircularProgressIndicator()
        } else {
            Text(label)
        }
    }

    if (showDialog) {
        AlertDialog(
            onDismissRequest = { showDialog = false },
            title = { Text(dialogTitle) },
            text = {
                if (handlers.isEmpty()) {
                    Text(emptyLabel)
                } else {
                    LazyColumn(modifier = Modifier.heightIn(max = 460.dp)) {
                        items(
                            items = handlers,
                            key = { it.component.flattenToShortString() },
                        ) { handler ->
                                                        ListItem(
                                headlineContent = { Text(handler.label) },
                                supportingContent = { Text(handler.packageName) },
                                modifier = Modifier.clickable {
                                    showDialog = false
                                    resolvedRegistry.openWith(uri, mimeType, handler)
                                    onOpened?.invoke(handler)
                                },
                            )
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showDialog = false }) {
                    Text(cancelLabel)
                }
            },
        )
    }
}

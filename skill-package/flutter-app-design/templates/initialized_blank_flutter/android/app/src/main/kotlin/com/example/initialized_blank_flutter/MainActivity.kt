package com.example.initialized_blank_flutter

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.hardware.display.DisplayManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.roundToInt

private const val OPEN_WITH_CHANNEL = "app.standard/open_with"

class MainActivity : FlutterActivity() {
    private lateinit var displayManager: DisplayManager
    private val displayListener = object : DisplayManager.DisplayListener {
        override fun onDisplayAdded(displayId: Int) = Unit

        override fun onDisplayRemoved(displayId: Int) = Unit

        override fun onDisplayChanged(displayId: Int) {
            if (displayId == currentDisplay()?.displayId) {
                applyPreferredHighRefreshMode()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureEdgeToEdge()
        displayManager = getSystemService(DisplayManager::class.java)
    }

    override fun onStart() {
        super.onStart()
        displayManager.registerDisplayListener(displayListener, null)
        applyPreferredHighRefreshMode()
    }

    override fun onResume() {
        super.onResume()
        applyPreferredHighRefreshMode()
    }

    override fun onStop() {
        displayManager.unregisterDisplayListener(displayListener)
        super.onStop()
    }

    @Suppress("DEPRECATION")
    private fun configureEdgeToEdge() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    private fun applyPreferredHighRefreshMode() {
        val activeDisplay = currentDisplay() ?: return
        val currentMode = activeDisplay.mode
        val preferredMode = activeDisplay.supportedModes
            .asSequence()
            .filter {
                it.physicalWidth == currentMode.physicalWidth &&
                    it.physicalHeight == currentMode.physicalHeight
            }
            .filter { it.refreshRate >= 90f }
            .maxByOrNull { it.refreshRate }
            ?: return

        val attributes = window.attributes
        if (attributes.preferredDisplayModeId == preferredMode.modeId) return
        attributes.preferredDisplayModeId = preferredMode.modeId
        window.attributes = attributes
    }

    @Suppress("DEPRECATION")
    private fun currentDisplay(): Display? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
        display
    } else {
        windowManager.defaultDisplay
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OPEN_WITH_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "queryHandlers" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "path is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(queryOpenWithHandlers(path))
                        } catch (error: RuntimeException) {
                            result.error("OPEN_WITH_QUERY_FAILED", error.message, null)
                        }
                    }

                    "openWith" -> {
                        val path = call.argument<String>("path")
                        val handlerId = call.argument<String>("handlerId")
                        if (path.isNullOrBlank() || handlerId.isNullOrBlank()) {
                            result.error(
                                "INVALID_ARGUMENT",
                                "path and handlerId are required",
                                null,
                            )
                            return@setMethodCallHandler
                        }
                        try {
                            openWithHandler(path, handlerId)
                            result.success(null)
                        } catch (error: RuntimeException) {
                            result.error("OPEN_WITH_FAILED", error.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun queryOpenWithHandlers(path: String): List<Map<String, Any?>> {
        val intent = createViewIntent(path)
        val iconSize = (40 * resources.displayMetrics.density)
            .roundToInt()
            .coerceAtLeast(40)
        val handlers = linkedMapOf<String, Map<String, Any?>>()
        for (resolveInfo in queryIntentActivities(intent)) {
            val activityInfo = resolveInfo.activityInfo ?: continue
            val component = ComponentName(activityInfo.packageName, activityInfo.name)
            val id = component.flattenToString()
            val resolvedLabel = resolveInfo.loadLabel(packageManager).toString().trim()
            val label = resolvedLabel.ifEmpty { activityInfo.packageName }
            val handler = linkedMapOf<String, Any?>(
                "id" to id,
                "label" to label,
                "detail" to activityInfo.packageName,
            )
            loadOpenWithIcon(resolveInfo, iconSize)?.let { handler["icon"] = it }
            handlers.putIfAbsent(id, handler)
        }
        return handlers.values.toList()
    }

    private fun loadOpenWithIcon(
        resolveInfo: ResolveInfo,
        size: Int,
    ): Map<String, Any>? {
        val source = resolveInfo.loadIcon(packageManager) ?: return null
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        source.setBounds(0, 0, size, size)
        source.draw(Canvas(bitmap))

        val pixels = IntArray(size * size)
        bitmap.getPixels(pixels, 0, size, 0, 0, size, size)
        val rgba = ByteArray(size * size * 4)
        for (index in pixels.indices) {
            val color = pixels[index]
            val offset = index * 4
            rgba[offset] = ((color shr 16) and 0xff).toByte()
            rgba[offset + 1] = ((color shr 8) and 0xff).toByte()
            rgba[offset + 2] = (color and 0xff).toByte()
            rgba[offset + 3] = ((color ushr 24) and 0xff).toByte()
        }
        return mapOf(
            "width" to size,
            "height" to size,
            "rgba" to rgba,
        )
    }

    private fun openWithHandler(path: String, handlerId: String) {
        val component = ComponentName.unflattenFromString(handlerId)
            ?: throw IllegalArgumentException("Invalid Android handler id")
        startActivity(createViewIntent(path).setComponent(component))
    }

    private fun createViewIntent(path: String): Intent {
        val (uri, mimeType) = resolveUriAndMimeType(path)
        return Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, mimeType)
            .addCategory(Intent.CATEGORY_DEFAULT)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }

    private fun resolveUriAndMimeType(path: String): Pair<Uri, String> {
        val uri = when {
            path.startsWith("content://") -> Uri.parse(path)
            path.startsWith("file://") -> {
                val filePath = requireNotNull(Uri.parse(path).path) { "Invalid file URI" }
                fileProviderUri(File(filePath))
            }
            else -> fileProviderUri(File(path))
        }
        val resolverMimeType = contentResolver.getType(uri)
        val extension = (uri.lastPathSegment ?: path)
            .substringAfterLast('.', missingDelimiterValue = "")
            .lowercase()
        val extensionMimeType = extension
            .takeIf { it.isNotEmpty() }
            ?.let(MimeTypeMap.getSingleton()::getMimeTypeFromExtension)
        return uri to (resolverMimeType ?: extensionMimeType ?: "*/*")
    }

    private fun fileProviderUri(file: File): Uri {
        require(file.isFile) { "File does not exist: ${file.path}" }
        val shareableFile = if (isInsideDirectory(file, codeCacheDir)) {
            val stagingDirectory = File(cacheDir, "open_with").apply { mkdirs() }
            file.copyTo(File(stagingDirectory, file.name), overwrite = true)
        } else {
            file
        }
        return FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.app_file_provider",
            shareableFile,
        )
    }

    private fun isInsideDirectory(file: File, directory: File): Boolean {
        val directoryPath = directory.canonicalFile.path.trimEnd(File.separatorChar) + File.separator
        return file.canonicalFile.path.startsWith(directoryPath)
    }


    @Suppress("DEPRECATION")
    private fun queryIntentActivities(intent: Intent): List<ResolveInfo> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                intent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
            )
        } else {
            packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
        }
    }
}

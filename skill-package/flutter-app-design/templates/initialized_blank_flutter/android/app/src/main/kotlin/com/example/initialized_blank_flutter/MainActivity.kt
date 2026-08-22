package com.example.initialized_blank_flutter

import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity


class MainActivity : FlutterActivity() {
        override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        requestPreferredHighRefreshMode()
    }


    override fun onResume() {
        super.onResume()
        requestPreferredHighRefreshMode()
    }

    @Suppress("DEPRECATION")
    private fun requestPreferredHighRefreshMode() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return

        val display = windowManager.defaultDisplay
        val currentMode = display.mode
        val preferred = display.supportedModes
            .asSequence()
            .filter {
                it.physicalWidth == currentMode.physicalWidth &&
                    it.physicalHeight == currentMode.physicalHeight
            }
            .maxByOrNull { it.refreshRate }
            ?: return

        if (preferred.refreshRate < 89f || preferred.modeId == currentMode.modeId) return

        val attributes = window.attributes
        attributes.preferredDisplayModeId = preferred.modeId
        window.attributes = attributes
    }
}
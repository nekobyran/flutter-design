package com.example.kotlindesign.widgets

import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.Shader
import android.graphics.drawable.Drawable

/** Theme-driven gradient background that rebuilds its shader only on bounds/color changes. */
class DesktopWallpaperDrawable(
    startColor: Int = 0xFFF7F2FA.toInt(),
    endColor: Int = 0xFFE8DEF8.toInt(),
) : Drawable() {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var start = startColor
    private var end = endColor

    fun setColors(startColor: Int, endColor: Int) {
        if (start == startColor && end == endColor) return
        start = startColor
        end = endColor
        rebuildShader()
        invalidateSelf()
    }

    override fun onBoundsChange(bounds: android.graphics.Rect) {
        super.onBoundsChange(bounds)
        rebuildShader()
    }

    private fun rebuildShader() {
        val b = bounds
        if (b.isEmpty) {
            paint.shader = null
            return
        }
        paint.shader = LinearGradient(
            b.left.toFloat(),
            b.top.toFloat(),
            b.right.toFloat(),
            b.bottom.toFloat(),
            start,
            end,
            Shader.TileMode.CLAMP,
        )
    }

    override fun draw(canvas: Canvas) {
        canvas.drawRect(bounds, paint)
    }

    override fun setAlpha(alpha: Int) {
        paint.alpha = alpha
        invalidateSelf()
    }

    override fun setColorFilter(colorFilter: ColorFilter?) {
        paint.colorFilter = colorFilter
        invalidateSelf()
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT
}

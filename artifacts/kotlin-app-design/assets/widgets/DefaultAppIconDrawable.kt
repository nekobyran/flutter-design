package com.example.kotlindesign.widgets

import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.drawable.Drawable
import kotlin.math.min

/** Deterministic, no-IO fallback icon drawable for app/item labels. */
class DefaultAppIconDrawable(
    private val label: String,
    private val glyph: String? = null,
    background: ColorStateList = ColorStateList.valueOf(0xFFE8DEF8.toInt()),
    foreground: ColorStateList = ColorStateList.valueOf(0xFF1D192B.toInt()),
) : Drawable() {

    private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        textAlign = Paint.Align.CENTER
        typeface = android.graphics.Typeface.DEFAULT_BOLD
    }
    private val rect = RectF()
    private var backgroundColors = background
    private var foregroundColors = foreground
    private val symbol: String = glyph?.trim()?.takeIf { it.isNotEmpty() }
        ?: label.trim().takeIf { it.isNotEmpty() }?.let(::firstCodePoint)
        ?: "?"

    init {
        onStateChange(state)
    }

    override fun isStateful(): Boolean = backgroundColors.isStateful || foregroundColors.isStateful

    override fun onStateChange(state: IntArray): Boolean {
        val bg = backgroundColors.getColorForState(state, backgroundColors.defaultColor)
        val fg = foregroundColors.getColorForState(state, foregroundColors.defaultColor)
        val changed = backgroundPaint.color != bg || textPaint.color != fg
        backgroundPaint.color = bg
        textPaint.color = fg
        if (changed) invalidateSelf()
        return changed
    }

    fun setColorLists(background: ColorStateList, foreground: ColorStateList) {
        backgroundColors = background
        foregroundColors = foreground
        onStateChange(state)
    }

    override fun onBoundsChange(bounds: android.graphics.Rect) {
        super.onBoundsChange(bounds)
        rect.set(bounds)
        textPaint.textSize = min(bounds.width(), bounds.height()) * 0.42f
    }

    override fun draw(canvas: Canvas) {
        val radius = min(rect.width(), rect.height()) * 0.24f
        canvas.drawRoundRect(rect, radius, radius, backgroundPaint)
        val baseline = rect.centerY() - (textPaint.ascent() + textPaint.descent()) / 2f
        canvas.drawText(symbol, rect.centerX(), baseline, textPaint)
    }

    override fun setAlpha(alpha: Int) {
        backgroundPaint.alpha = alpha
        textPaint.alpha = alpha
        invalidateSelf()
    }

    override fun setColorFilter(colorFilter: ColorFilter?) {
        backgroundPaint.colorFilter = colorFilter
        textPaint.colorFilter = colorFilter
        invalidateSelf()
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT

    private fun firstCodePoint(text: String): String {
        val codePoint = text.codePointAt(0)
        return String(Character.toChars(codePoint))
    }
}

package com.example.kotlindesign.widgets

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.util.AttributeSet
import android.view.View
import kotlin.math.max

/** Lightweight miniature window-layout preview with no per-frame object allocation. */
class WindowPreviewView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : View(context, attrs, defStyleAttr) {

    data class WindowRect(
        val left: Float,
        val top: Float,
        val right: Float,
        val bottom: Float,
        val focused: Boolean = false,
    )

    private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val windowPaint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val outlinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
    private val drawingRect = RectF()
    private val contentRect = RectF()
    private var windows: List<WindowRect> = emptyList()
    private var density = resources.displayMetrics.density
    private var radiusPx = 10f * density
    private var normalWindowColor: Int = 0xFFFFFFFF.toInt()
    private var focusedWindowColor: Int = 0xFF6750A4.toInt()

    init {
        setPalette(
            surface = 0xFFF5F5F5.toInt(),
            window = 0xFFFFFFFF.toInt(),
            outline = 0x33000000,
            focused = 0xFF6750A4.toInt(),
        )
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    fun setPalette(surface: Int, window: Int, outline: Int, focused: Int) {
        backgroundPaint.color = surface
        normalWindowColor = window
        focusedWindowColor = focused
        outlinePaint.color = outline
        outlinePaint.strokeWidth = max(1f, density)
        invalidate()
    }

    fun setWindows(value: List<WindowRect>) {
        windows = value.toList()
        invalidate()
    }

    /** Set a meaningful description only when the preview itself conveys information. */
    fun setPreviewDescription(description: CharSequence?) {
        contentDescription = description
        importantForAccessibility = if (description.isNullOrBlank()) {
            IMPORTANT_FOR_ACCESSIBILITY_NO
        } else {
            IMPORTANT_FOR_ACCESSIBILITY_YES
        }
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        density = resources.displayMetrics.density
        radiusPx = 10f * density
        outlinePaint.strokeWidth = max(1f, density)
        val inset = 8f * density
        contentRect.set(
            inset,
            inset,
            (w - inset).coerceAtLeast(inset),
            (h - inset).coerceAtLeast(inset),
        )
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        canvas.drawRoundRect(contentRect, radiusPx * 1.4f, radiusPx * 1.4f, backgroundPaint)

        val rtl = layoutDirection == LAYOUT_DIRECTION_RTL
        val cw = contentRect.width()
        val ch = contentRect.height()
        for (window in windows) {
            val normalizedLeft = if (rtl) 1f - window.right else window.left
            val normalizedRight = if (rtl) 1f - window.left else window.right
            drawingRect.set(
                contentRect.left + normalizedLeft.coerceIn(0f, 1f) * cw,
                contentRect.top + window.top.coerceIn(0f, 1f) * ch,
                contentRect.left + normalizedRight.coerceIn(0f, 1f) * cw,
                contentRect.top + window.bottom.coerceIn(0f, 1f) * ch,
            )
            if (drawingRect.right <= drawingRect.left || drawingRect.bottom <= drawingRect.top) continue
            windowPaint.color = if (window.focused) focusedWindowColor else normalWindowColor
            canvas.drawRoundRect(drawingRect, radiusPx, radiusPx, windowPaint)
            canvas.drawRoundRect(drawingRect, radiusPx, radiusPx, outlinePaint)
        }
    }
}

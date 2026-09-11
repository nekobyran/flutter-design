package cc.nekobyran.flutter_design

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.RectF
import android.os.Build
import android.provider.Settings
import android.text.TextPaint
import android.text.TextUtils
import android.view.Choreographer
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.pow

private const val COMPACT_WIDTH_DP = 120f
private const val COMPACT_HEIGHT_DP = 27f
private const val MESSAGE_WIDTH_DP = 330f
private const val MESSAGE_HEIGHT_DP = 82f
private const val TOP_OFFSET_DP = 10f
private const val DISPLAY_DURATION_MS = 5_000L
private const val CONTENT_ENTER_DURATION_MS = 220L
private const val CONTENT_EXIT_DURATION_MS = 280L
private const val CONTENT_ENTER_OFFSET_DP = 7f
private const val SPRING_STIFFNESS = 0.10f
private const val SPRING_DAMPING = 0.68f
private const val REVERSE_MOMENTUM_RETENTION = 0.35f
private const val RETARGET_VELOCITY_DISTANCE_RATIO = 0.20f

/**
 * Application-owned topmost Dynamic Island message window.
 *
 * Motion/geometry deliberately matches the public WinIsland behavior used by
 * FlutterDesign: 120x27 compact geometry, 330x82 notification geometry,
 * 0.10/0.68 width-height-radius springs, 35% reverse momentum retention,
 * 20% remaining-distance velocity cap, 220ms ease-out content entrance and
 * 280ms content fade exit. This is an independent Android implementation; no
 * WinIsland source is embedded in the app.
 */
class DynamicIslandMessageOverlay(
    private val context: Context,
    private val onActivate: () -> Unit,
) {
    private val appContext = context.applicationContext
    private val windowManager = appContext.getSystemService(WindowManager::class.java)
    private var view: DynamicIslandMessageView? = null
    private var layoutParams: WindowManager.LayoutParams? = null

    fun isSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M

    fun hasPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(appContext)

    fun show(appName: String, title: String, message: String, durationMs: Long) {
        check(hasPermission()) { "Display-over-other-apps permission is required." }
        val islandView = view ?: DynamicIslandMessageView(appContext, ::resizeWindow, onActivate).also {
            view = it
            val params = createLayoutParams(COMPACT_WIDTH_DP, COMPACT_HEIGHT_DP)
            layoutParams = params
            windowManager.addView(it, params)
        }
        islandView.show(
            appName = appName,
            title = title,
            message = message,
            durationMs = durationMs.coerceAtLeast(400L),
        )
    }

    fun hide() {
        view?.dismiss()
    }

    fun dispose() {
        val islandView = view ?: return
        islandView.dispose()
        runCatching { windowManager.removeViewImmediate(islandView) }
        view = null
        layoutParams = null
    }

    private fun resizeWindow(widthPx: Int, heightPx: Int, remove: Boolean) {
        val islandView = view ?: return
        if (remove) {
            runCatching { windowManager.removeView(islandView) }
            view = null
            layoutParams = null
            return
        }
        val params = layoutParams ?: return
        val width = widthPx.coerceAtLeast(dp(COMPACT_WIDTH_DP).toInt())
        val height = heightPx.coerceAtLeast(dp(COMPACT_HEIGHT_DP).toInt())
        if (params.width == width && params.height == height) return
        params.width = width
        params.height = height
        runCatching { windowManager.updateViewLayout(islandView, params) }
    }

    @Suppress("DEPRECATION")
    private fun createLayoutParams(widthDp: Float, heightDp: Float): WindowManager.LayoutParams {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }
        return WindowManager.LayoutParams(
            dp(widthDp).toInt(),
            dp(heightDp).toInt(),
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(TOP_OFFSET_DP).toInt()
            title = "Luma UI Lab Dynamic Island"
        }
    }

    private fun dp(value: Float): Float = value * appContext.resources.displayMetrics.density
}

private class DynamicIslandMessageView(
    context: Context,
    private val resizeWindow: (widthPx: Int, heightPx: Int, remove: Boolean) -> Unit,
    private val onActivate: () -> Unit,
) : View(context), Choreographer.FrameCallback {
    private val density = resources.displayMetrics.density
    private val backgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK }
    private val iconBackgroundPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(31, 255, 255, 255)
    }
    private val iconPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        strokeWidth = dp(2f)
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    private val appPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(166, 255, 255, 255)
        textSize = dp(11f)
    }
    private val titlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        textSize = dp(13f)
        isFakeBoldText = true
    }
    private val detailPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.argb(184, 255, 255, 255)
        textSize = dp(11f)
    }

    private val widthSpring = WinIslandSpring(dp(COMPACT_WIDTH_DP))
    private val heightSpring = WinIslandSpring(dp(COMPACT_HEIGHT_DP))
    private val radiusSpring = WinIslandSpring(dp(COMPACT_HEIGHT_DP) / 2f)
    private var appName = "Luma UI Lab"
    private var title = ""
    private var message = ""
    private var contentEnterStartedNanos = 0L
    private var contentExitStartedNanos = 0L
    private var dismissAtNanos = 0L
    private var lastFrameNanos = 0L
    private var posted = false
    private var dismissing = false
    private var disposed = false

    init {
        isClickable = true
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_YES
        contentDescription = "灵动岛消息"
        setLayerType(LAYER_TYPE_HARDWARE, null)
    }

    fun show(appName: String, title: String, message: String, durationMs: Long) {
        val now = System.nanoTime()
        this.appName = appName.ifBlank { "Luma UI Lab" }
        this.title = title
        this.message = message
        contentDescription = "${this.appName}，$title，$message"
        dismissing = false
        contentExitStartedNanos = 0L
        contentEnterStartedNanos = now
        dismissAtNanos = now + durationMs * 1_000_000L
        widthSpring.retarget(dp(MESSAGE_WIDTH_DP))
        heightSpring.retarget(dp(MESSAGE_HEIGHT_DP))
        radiusSpring.retarget(dp(MESSAGE_HEIGHT_DP) / 2f)
        if (reducedMotion()) {
            widthSpring.snap()
            heightSpring.snap()
            radiusSpring.snap()
        }
        requestFrame()
    }

    fun dismiss() {
        if (dismissing || disposed) return
        dismissing = true
        contentExitStartedNanos = System.nanoTime()
        widthSpring.retarget(dp(COMPACT_WIDTH_DP))
        heightSpring.retarget(dp(COMPACT_HEIGHT_DP))
        radiusSpring.retarget(dp(COMPACT_HEIGHT_DP) / 2f)
        if (reducedMotion()) {
            widthSpring.snap()
            heightSpring.snap()
            radiusSpring.snap()
        }
        requestFrame()
    }

    fun dispose() {
        disposed = true
        if (posted) {
            Choreographer.getInstance().removeFrameCallback(this)
            posted = false
        }
    }

    override fun doFrame(frameTimeNanos: Long) {
        posted = false
        if (disposed) return
        if (!dismissing && dismissAtNanos > 0L && frameTimeNanos >= dismissAtNanos) {
            dismiss()
        }
        val reduced = reducedMotion()
        if (lastFrameNanos == 0L) lastFrameNanos = frameTimeNanos
        val elapsedSeconds = ((frameTimeNanos - lastFrameNanos).coerceAtLeast(0L) / 1_000_000_000.0).toFloat()
        lastFrameNanos = frameTimeNanos
        if (reduced) {
            widthSpring.snap()
            heightSpring.snap()
            radiusSpring.snap()
        } else {
            val dt = (elapsedSeconds * 60f).coerceIn(0.1f, 6f)
            widthSpring.tick(dt)
            heightSpring.tick(dt)
            radiusSpring.tick(dt)
        }
        resizeWindow(widthSpring.value.toInt(), heightSpring.value.toInt(), false)
        invalidate()

        val exitFinished = dismissing && contentExitProgress(frameTimeNanos) <= 0f
        if (exitFinished && widthSpring.isSettled && heightSpring.isSettled && radiusSpring.isSettled) {
            resizeWindow(widthSpring.value.toInt(), heightSpring.value.toInt(), true)
            dispose()
            return
        }
        if (!dismissing || !exitFinished || !widthSpring.isSettled || !heightSpring.isSettled || !radiusSpring.isSettled) {
            requestFrame()
        }
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return
        val radius = radiusSpring.value.coerceIn(0f, h / 2f)
        canvas.drawRoundRect(RectF(0f, 0f, w, h), radius, radius, backgroundPaint)

        val now = System.nanoTime()
        val alpha = (contentEnterProgress(now) * contentExitProgress(now)).coerceIn(0f, 1f)
        if (alpha <= 0f) return
                canvas.save()
        val clipPath = Path().apply {
            addRoundRect(RectF(0f, 0f, w, h), radius, radius, Path.Direction.CW)
        }
        canvas.clipPath(clipPath)
        val finalWidth = dp(MESSAGE_WIDTH_DP)
        val finalLeft = (w - finalWidth) / 2f
        val translateY = (1f - contentEnterProgress(now)) * dp(CONTENT_ENTER_OFFSET_DP)
        canvas.translate(0f, translateY)
        drawContent(canvas, finalLeft, alpha)
        canvas.restore()
    }

        private fun drawContent(canvas: Canvas, finalLeft: Float, alpha: Float) {
        val finalWidth = dp(MESSAGE_WIDTH_DP)
        val iconSize = dp(42f)
        val iconLeft = finalLeft + dp(18f)
        val iconTop = (dp(MESSAGE_HEIGHT_DP) - iconSize) / 2f
        iconBackgroundPaint.alpha = (31 * alpha).toInt().coerceIn(0, 255)
        canvas.drawRoundRect(
            RectF(iconLeft, iconTop, iconLeft + iconSize, iconTop + iconSize),
            dp(11f),
            dp(11f),
            iconBackgroundPaint,
        )
        iconPaint.alpha = (255 * alpha).toInt().coerceIn(0, 255)
        val cx = iconLeft + iconSize / 2f
        val cy = iconTop + iconSize / 2f
        val bellTop = cy - dp(8f)
        val bellBottom = cy + dp(6f)
        canvas.drawArc(RectF(cx - dp(7f), bellTop, cx + dp(7f), bellBottom), 200f, 140f, false, iconPaint)
        canvas.drawLine(cx - dp(7f), cy + dp(3f), cx + dp(7f), cy + dp(3f), iconPaint)
        canvas.drawCircle(cx, cy + dp(8f), dp(1.2f), iconPaint)

        val textLeft = finalLeft + dp(72f)
        val textRight = finalLeft + finalWidth - dp(18f)
        val maxTextWidth = (textRight - textLeft).coerceAtLeast(0f)
        if (maxTextWidth <= 0f) return
        drawLine(canvas, appName, textLeft, dp(22f), appPaint, maxTextWidth, alpha)
        drawLine(canvas, title, textLeft, dp(43f), titlePaint, maxTextWidth, alpha)
        if (message.isNotEmpty()) {
            drawLine(canvas, message, textLeft, dp(64f), detailPaint, maxTextWidth, alpha)
        }
    }

    private fun drawLine(
        canvas: Canvas,
        raw: String,
        x: Float,
        baseline: Float,
        paint: TextPaint,
        maxWidth: Float,
        alpha: Float,
    ) {
        if (raw.isEmpty()) return
        val previousAlpha = paint.alpha
        paint.alpha = (previousAlpha * alpha).toInt().coerceIn(0, 255)
        val text = TextUtils.ellipsize(raw, paint, maxWidth, TextUtils.TruncateAt.END).toString()
        canvas.drawText(text, x, baseline, paint)
        paint.alpha = previousAlpha
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.action == MotionEvent.ACTION_UP) {
            performClick()
            return true
        }
        return event.action == MotionEvent.ACTION_DOWN || super.onTouchEvent(event)
    }

    override fun performClick(): Boolean {
        super.performClick()
        onActivate()
        dismiss()
        return true
    }

    private fun requestFrame() {
        if (posted || disposed) return
        posted = true
        Choreographer.getInstance().postFrameCallback(this)
    }

    private fun contentEnterProgress(nowNanos: Long): Float {
        if (contentEnterStartedNanos == 0L) return 0f
        if (reducedMotion()) return 1f
        val linear = ((nowNanos - contentEnterStartedNanos).coerceAtLeast(0L) / 1_000_000.0 / CONTENT_ENTER_DURATION_MS)
            .toFloat()
            .coerceIn(0f, 1f)
        return easeOutCubic(linear)
    }

    private fun contentExitProgress(nowNanos: Long): Float {
        if (contentExitStartedNanos == 0L) return 1f
        if (reducedMotion()) return 0f
        return (1f - ((nowNanos - contentExitStartedNanos).coerceAtLeast(0L) / 1_000_000.0 / CONTENT_EXIT_DURATION_MS).toFloat())
            .coerceIn(0f, 1f)
    }

    private fun reducedMotion(): Boolean = runCatching {
        Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    }.getOrDefault(false)

    private fun dp(value: Float): Float = value * density

    private fun easeOutCubic(value: Float): Float = 1f - (1f - value).pow(3)
}

private class WinIslandSpring(initial: Float) {
    var value: Float = initial
        private set
    var velocity: Float = 0f
        private set
    private var target: Float = initial

    fun retarget(nextTarget: Float) {
        if (abs(target - nextTarget) <= Float.MIN_VALUE) return
        target = nextTarget
        val distance = target - value
        if (abs(distance) <= Float.MIN_VALUE) {
            snap()
            return
        }
        val speed = if (velocity * distance < 0f) {
            abs(velocity) * REVERSE_MOMENTUM_RETENTION
        } else {
            abs(velocity)
        }
        velocity = min(speed, abs(distance) * RETARGET_VELOCITY_DISTANCE_RATIO) * if (distance < 0f) -1f else 1f
    }

    fun tick(dt: Float) {
        val force = (target - value) * SPRING_STIFFNESS * dt
        velocity = (velocity + force) * SPRING_DAMPING.pow(dt)
        value += velocity * dt
        if (!value.isFinite() || !velocity.isFinite()) {
            snap()
        } else if (isSettled) {
            snap()
        }
    }

    val isSettled: Boolean
        get() = abs(target - value) <= 0.04f && abs(velocity) <= 0.004f

    fun snap() {
        value = target
        velocity = 0f
    }
}

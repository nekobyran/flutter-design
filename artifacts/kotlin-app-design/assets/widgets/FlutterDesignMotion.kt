package com.example.kotlindesign.widgets

import android.provider.Settings
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.Easing
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalContext

/** Exact Android-side counterparts of FlutterDesign's shared motion constants. */
object FlutterDesignMotion {
    const val IndependentPagePushMillis = 260
    const val IndependentPagePopMillis = 300
    const val IndependentPageTranslationFraction = 0.16f
    const val IndependentPageOutgoingFadeCompletion = 0.58f
    const val IndependentPageIncomingFadeStart = 0f
    const val IndependentPageIncomingFadeCompletion = 0.85f
    const val IndependentPagePopForegroundMotionCompletion = 0.22f
    const val IndependentPagePopForegroundFadeCompletion = 0.26f
    const val IndependentPagePopBackgroundFadeStart = 0.15f
    const val IndependentPagePopBackgroundFadeCompletion = 1f

    const val SidebarOpenMillis = 192
    const val SidebarCloseMillis = 160
    const val SidebarParallaxFactor = 0.5f
    const val SidebarViewportFraction = 0.28f
    const val SidebarMinWidthDp = 248f
    const val SidebarMaxWidthDp = 428f
        const val SidebarMasterDetailMillis = 180

        const val NavigationIndicatorMillis = 280
    const val NavigationIndicatorReverseMillis = 240
                const val NavigationContentMillis = 180
    const val NavigationContentTravelDp = 12f
    const val ContentPageSwitcherMillis = 220
    const val GridReflowMillis = 260
    val GridReflowEasing: Easing = CubicBezierEasing(0.33f, 1f, 0.68f, 1f)

    const val ConnectedModalEnterMillis = 320
    const val ConnectedModalExitMillis = 220
    const val DockLauncherEnterMillis = 260
    const val DockLauncherExitMillis = 180
    const val WorkspaceMorphEnterMillis = 360
    const val WorkspaceMorphExitMillis = 300
    const val StaggeredContentEnterMillis = 300
    const val StaggeredContentExitMillis = 180
    const val WallpaperCrossfadeMillis = 420
    const val DetachableTransitionEnterMillis = 340
    const val DetachableTransitionExitMillis = 280
    const val MotionMaxFrameDeltaMillis = 34
    const val MotionFixedStepMicros = 8333
    const val MotionCriticalSpringMass = 1f
    const val MotionCriticalSpringStiffness = 420f
    const val MotionCriticalSpringDamping = 40.987804f


    const val CategoryBarMillis = 220
    const val CategoryIndicatorDragScale = 1.14f
    const val CategoryIndicatorThickness = 3f
    const val CategoryIndicatorDragThickness = 6f
    const val CategoryIndicatorScaleMillis = 60
    const val CategoryIndicatorMoveMillis = 300
    const val MultiSelectVisibilityMillis = 160
    const val MultiSelectActionScrollMillis = 220

    // Flutter MenuAnchor defaults used by AppAdaptiveActionMenu.
    const val MenuOpenMillis = 500
    const val MenuCloseMillis = 150
    const val MenuPanelOpenFadeMillis = 50
    const val MenuPanelCloseFadeDelayMillis = 100
    const val MenuItemRelativeFadeInDuration = 0.5f
    const val MenuItemRelativeFadeOutDuration = 1f / 3f
    const val MenuItemRelativeFadeOutDelay = 1f / 3f


    const val MaterialDialogEnterMillis = 400
    const val MaterialDialogExitMillis = 150
    const val MaterialDialogBeginScale = 0.80f

    const val SplitHandleStateMillis = 120
    const val SplitSpringMass = 1f
    const val SplitSpringStiffness = 420f
    const val SplitSpringDamping = 30f

                        val NavigationIndicatorEasing: Easing = CubicBezierEasing(0.2f, 0f, 0f, 1f)
    val NavigationContentEasing: Easing = CubicBezierEasing(0.2f, 0f, 0f, 1f)
    val NavigationIndicatorReverseEasing: Easing = CubicBezierEasing(0.3f, 0f, 0.8f, 0.15f)

    val EaseOutCubic: Easing = CubicBezierEasing(0.215f, 0.61f, 0.355f, 1f)
    val EaseOutQuart: Easing = CubicBezierEasing(0.25f, 1f, 0.5f, 1f)

    val EaseInCubic: Easing = CubicBezierEasing(0.55f, 0.055f, 0.675f, 0.19f)
    val EaseOutSine: Easing = CubicBezierEasing(0.39f, 0.575f, 0.565f, 1f)
        val EaseInOutCubic: Easing = CubicBezierEasing(0.645f, 0.045f, 0.355f, 1f)
    val Ease: Easing = CubicBezierEasing(0.25f, 0.1f, 0.25f, 1f)
    val MaterialDialogEnterEasing: Easing = CubicBezierEasing(0.1f, 0.7f, 0.1f, 1f)
    val MaterialDialogExitEasing: Easing = CubicBezierEasing(0.3f, 0f, 0.8f, 0.2f)
    val MenuPanelHeightForwardEasing: Easing = CubicBezierEasing(0.3f, 0f, 0f, 1f)
    val MaterialEmphasizedAccelerate: Easing = CubicBezierEasing(0.3f, 0f, 0.8f, 0.15f)


    /** Flutter Curves.easeInOutCubicEmphasized, including its exact ThreePointCubic split. */
    val EaseInOutCubicEmphasized: Easing = ThreePointCubicEasing(
        a1x = 0.05f,
        a1y = 0f,
        b1x = 0.133333f,
        b1y = 0.06f,
        midpointX = 0.166666f,
        midpointY = 0.4f,
        a2x = 0.208333f,
        a2y = 0.82f,
        b2x = 0.25f,
        b2y = 1f,
    )

    fun reverse(easing: Easing): Easing = Easing { fraction ->
        1f - easing.transform(1f - fraction.coerceIn(0f, 1f))
    }
}

/** Piecewise cubic Bézier easing equivalent to Flutter's ThreePointCubic. */
private class ThreePointCubicEasing(
    a1x: Float,
    a1y: Float,
    b1x: Float,
    b1y: Float,
    private val midpointX: Float,
    private val midpointY: Float,
    a2x: Float,
    a2y: Float,
    b2x: Float,
    b2y: Float,
) : Easing {
    private val first = CubicBezierEasing(
        a1x / midpointX,
        a1y / midpointY,
        b1x / midpointX,
        b1y / midpointY,
    )
    private val second = CubicBezierEasing(
        (a2x - midpointX) / (1f - midpointX),
        (a2y - midpointY) / (1f - midpointY),
        (b2x - midpointX) / (1f - midpointX),
        (b2y - midpointY) / (1f - midpointY),
    )

    override fun transform(fraction: Float): Float {
        val t = fraction.coerceIn(0f, 1f)
        return if (t <= midpointX) {
            midpointY * first.transform(t / midpointX)
        } else {
            midpointY + (1f - midpointY) * second.transform((t - midpointX) / (1f - midpointX))
        }
    }
}

@Composable
fun flutterDesignReducedMotion(): Boolean {
    val context = LocalContext.current
    return runCatching {
        Settings.Global.getFloat(
            context.contentResolver,
            Settings.Global.ANIMATOR_DURATION_SCALE,
            1f,
        ) == 0f
    }.getOrDefault(false)
}

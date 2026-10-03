package com.example.kotlindesign.widgets

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition

import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.togetherWith

import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import kotlin.math.roundToInt

/**
 * FlutterDesign independent-page shared-axis/fade-through transition.
 * Use only for a real independent destination that owns its own Back/Pop step.
  * Same-page tab/navigation/detail-slot replacement must use the shared AppContentPageSwitcher short fade + subtle horizontal settle instead.
 * Push and pop intentionally use different timing, exactly matching FlutterDesign.
 */
@Composable
fun <T : Any> AppIndependentPageSwitcher(
    target: T?,
    modifier: Modifier = Modifier,
    root: @Composable () -> Unit,
    page: @Composable (T) -> Unit,
) {
    val reducedMotion = flutterDesignReducedMotion()
        AnimatedContent(
        targetState = target,
        modifier = modifier.fillMaxSize(),
            transitionSpec = {
                if (reducedMotion) {
                    (EnterTransition.None togetherWith ExitTransition.None)
                } else if (targetState != null) {
                    val pushMillis = FlutterDesignMotion.IndependentPagePushMillis
                    val incomingFadeMillis =
                        (pushMillis * FlutterDesignMotion.IndependentPageIncomingFadeCompletion).roundToInt()
                    val outgoingFadeMillis =
                        (pushMillis * FlutterDesignMotion.IndependentPageOutgoingFadeCompletion).roundToInt()
                    (
                        slideInHorizontally(
                            animationSpec = tween(
                                durationMillis = pushMillis,
                                easing = FlutterDesignMotion.EaseInOutCubicEmphasized,
                            ),
                            initialOffsetX = { width ->
                                (width * FlutterDesignMotion.IndependentPageTranslationFraction).roundToInt()
                            },
                        ) + fadeIn(
                            animationSpec = tween(
                                durationMillis = incomingFadeMillis,
                                easing = FlutterDesignMotion.EaseOutCubic,
                            ),
                        )
                    ) togetherWith (
                        slideOutHorizontally(
                            animationSpec = tween(
                                durationMillis = pushMillis,
                                easing = FlutterDesignMotion.EaseInOutCubicEmphasized,
                            ),
                            targetOffsetX = { width ->
                                -(width * FlutterDesignMotion.IndependentPageTranslationFraction).roundToInt()
                            },
                        ) + fadeOut(
                            animationSpec = tween(
                                durationMillis = outgoingFadeMillis,
                                easing = FlutterDesignMotion.EaseOutCubic,
                            ),
                        )
                    )
                } else {
                    val popMillis = FlutterDesignMotion.IndependentPagePopMillis
                    val foregroundMotionMillis =
                        (popMillis * FlutterDesignMotion.IndependentPagePopForegroundMotionCompletion).roundToInt()
                    val foregroundFadeMillis =
                        (popMillis * FlutterDesignMotion.IndependentPagePopForegroundFadeCompletion).roundToInt()
                    val backgroundFadeDelay =
                        (popMillis * FlutterDesignMotion.IndependentPagePopBackgroundFadeStart).roundToInt()
                    val backgroundFadeMillis = popMillis - backgroundFadeDelay
                    (
                        slideInHorizontally(
                            animationSpec = tween(
                                durationMillis = popMillis,
                                easing = FlutterDesignMotion.EaseInCubic,
                            ),
                            initialOffsetX = { width ->
                                -(width * FlutterDesignMotion.IndependentPageTranslationFraction).roundToInt()
                            },
                        ) + fadeIn(
                            animationSpec = tween(
                                durationMillis = backgroundFadeMillis,
                                delayMillis = backgroundFadeDelay,
                                easing = FlutterDesignMotion.reverse(FlutterDesignMotion.EaseInCubic),
                            ),
                        )
                    ) togetherWith (
                        slideOutHorizontally(
                            animationSpec = tween(
                                durationMillis = foregroundMotionMillis,
                                easing = FlutterDesignMotion.reverse(FlutterDesignMotion.EaseOutSine),
                            ),
                            targetOffsetX = { width ->
                                (width * FlutterDesignMotion.IndependentPageTranslationFraction).roundToInt()
                            },
                        ) + fadeOut(
                            animationSpec = tween(
                                durationMillis = foregroundFadeMillis,
                                easing = FlutterDesignMotion.reverse(FlutterDesignMotion.EaseOutSine),
                            ),
                        )
                    )
                                }

            },
                    label = "flutter-design-independent-page",
    ) { state ->
        // The route surface belongs to the animated child. This makes the
        // incoming detail background fade while it is still moving instead of
        // painting an always-opaque Surface behind the transition.
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.surface,
        ) {
            if (state == null) root() else page(state)
        }
    }
}

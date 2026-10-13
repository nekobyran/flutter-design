package com.example.kotlindesign.widgets

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.VectorConverter
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

enum class AppMotionDamping(val ratio: Float) {
    Underdamped(0.65f), Critical(1f), Overdamped(1.5f)
}

data class AppMotionValues(
    val opacity: Float = 1f,
    val offset: Offset = Offset.Zero,
    val borderRadius: Float = 0f,
    val scale: Float = 1f,
    val rotation: Float = 0f,
)

/** Public paint-effects state. Offset/radius are dp; rotation is radians. */
class AppMotionEffectController(initialValues: AppMotionValues = AppMotionValues()) {
    internal val opacity = Animatable(initialValues.opacity)
    internal val offset = Animatable(initialValues.offset, Offset.VectorConverter)
    internal val radius = Animatable(initialValues.borderRadius)
    internal val scale = Animatable(initialValues.scale)
    internal val rotation = Animatable(initialValues.rotation)

    val value: AppMotionValues
        get() = AppMotionValues(opacity.value, offset.value, radius.value, scale.value, rotation.value)

    /** Snapshot velocity before starting replacements; do not cancel first. */
    fun animateTo(
        scope: CoroutineScope,
        target: AppMotionValues,
        damping: AppMotionDamping = AppMotionDamping.Critical,
        stiffness: Float = 400f,
        reducedMotion: Boolean = false,
    ) {
        val opacityVelocity = opacity.velocity
        val offsetVelocity = offset.velocity
        val radiusVelocity = radius.velocity
        val scaleVelocity = scale.velocity
        val rotationVelocity = rotation.velocity
        scope.launch {
            if (reducedMotion) opacity.snapTo(target.opacity)
            else opacity.animateTo(target.opacity, spring(damping.ratio, stiffness), opacityVelocity)
        }
        scope.launch {
            if (reducedMotion) offset.snapTo(target.offset)
            else offset.animateTo(target.offset, spring(damping.ratio, stiffness), offsetVelocity)
        }
        scope.launch {
            if (reducedMotion) radius.snapTo(target.borderRadius)
            else radius.animateTo(target.borderRadius, spring(damping.ratio, stiffness), radiusVelocity)
        }
        scope.launch {
            if (reducedMotion) scale.snapTo(target.scale)
            else scale.animateTo(target.scale, spring(damping.ratio, stiffness), scaleVelocity)
        }
        scope.launch {
            if (reducedMotion) rotation.snapTo(target.rotation)
            else rotation.animateTo(target.rotation, spring(damping.ratio, stiffness), rotationVelocity)
        }
    }
}

@Composable
fun rememberAppMotionEffectController(
    initialValues: AppMotionValues = AppMotionValues(),
): AppMotionEffectController = remember { AppMotionEffectController(initialValues) }

/** Wrap any existing component, keeping its layout and mounted content. */
@Composable
fun AppMotionEffects(
    target: AppMotionValues = AppMotionValues(),
    modifier: Modifier = Modifier,
    damping: AppMotionDamping = AppMotionDamping.Critical,
    stiffness: Float = 400f,
    initialValues: AppMotionValues = target,
    reducedMotion: Boolean = flutterDesignReducedMotion(),
    content: @Composable () -> Unit,
) {
    val controller = rememberAppMotionEffectController(initialValues)
    val scope = rememberCoroutineScope()
    val previous = remember { arrayOf<Any?>(null) }
    val request = listOf(target, damping, stiffness, reducedMotion)
    SideEffect {
        if (previous[0] != request) {
            previous[0] = request
            controller.animateTo(scope, target, damping, stiffness, reducedMotion)
        }
    }
    AppMotionEffects(controller, modifier, content)
}

/** Controlled form; the caller owns target changes and coroutine scope. */
@Composable
fun AppMotionEffects(
    controller: AppMotionEffectController,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Box(modifier.graphicsLayer {
        val values = controller.value
        alpha = values.opacity.coerceIn(0f, 1f)
        translationX = values.offset.x.dp.toPx()
        translationY = values.offset.y.dp.toPx()
        scaleX = values.scale.coerceAtLeast(0f)
        scaleY = scaleX
        rotationZ = Math.toDegrees(values.rotation.toDouble()).toFloat()
        shape = RoundedCornerShape(values.borderRadius.coerceAtLeast(0f).dp)
        clip = true
    }) { content() }
}

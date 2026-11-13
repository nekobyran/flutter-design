#version 460 core
#include <flutter/runtime_effect.glsl>

// Self-authored liquid glass effect for FlutterDesign.
// Uniform order mirrors LiquidGlassShaderPainter (sampler excluded).
uniform float uWidth;
uniform float uHeight;
uniform float uOriginX;
uniform float uOriginY;
uniform float uScaleX;
uniform float uScaleY;
uniform float uLensX;
uniform float uLensY;
uniform float uLensRadius;
uniform float uLensMagnify;
uniform float uCornerRadius;
uniform float uRefraction;
uniform float uEdgeWidth;
uniform float uTintR;
uniform float uTintG;
uniform float uTintB;
uniform float uTintA;
uniform float uAccentR;
uniform float uAccentG;
uniform float uAccentB;
uniform float uIntensity;
uniform float uChromatic;
uniform float uSpecular;
uniform sampler2D uTexture;

out vec4 fragColor;

float sdRoundRect(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r, r);
  return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0, 0.0))) - r;
}

vec4 sampleGlass(vec2 uv) {
  vec2 coord = vec2(
    uOriginX + clamp(uv.x, 0.0, 1.0) * uScaleX,
    uOriginY + clamp(uv.y, 0.0, 1.0) * uScaleY
  );
  return texture(uTexture, coord);
}

void main() {
  vec2 size = vec2(max(uWidth, 1.0), max(uHeight, 1.0));
  vec2 p = FlutterFragCoord().xy;
  vec2 halfSize = size * 0.5;
  float radius = clamp(uCornerRadius, 0.0, min(halfSize.x, halfSize.y));
  float edge = sdRoundRect(p - halfSize, halfSize, radius);
  float inside = clamp(0.5 - edge, 0.0, 1.0);
  if (inside <= 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  vec2 uv = clamp(p / size, vec2(0.0), vec2(1.0));
  vec2 lensCenter = vec2(uLensX, uLensY);
  vec2 lensUv = lensCenter / size;

  // The selected destination acts as a weak convex lens.
  float lensDistance = distance(p, lensCenter);
  float lensFalloff = 1.0 -
      smoothstep(uLensRadius * 0.15, max(uLensRadius, 0.001), lensDistance);
  lensFalloff = lensFalloff * lensFalloff * (3.0 - 2.0 * lensFalloff);
  float lens = lensFalloff * clamp(uIntensity, 0.0, 1.0);
  vec2 lensUvSample = lensUv + (uv - lensUv) * mix(1.0, uLensMagnify, lens);
  vec2 lensPx = lensUvSample * size;

  // Optical bend close to the capsule rim.
  vec2 centred = (p - halfSize) / max(halfSize, vec2(0.001, 0.001));
  vec2 normal = normalize(centred + vec2(0.00001, 0.00001));
  float interiorDepth = max(0.0, -edge);
  float rimBand =
      1.0 - smoothstep(0.0, max(uEdgeWidth, 0.001), interiorDepth);
  vec2 bend = -normal * rimBand * rimBand * uRefraction;
  vec2 basePx = mix(p, lensPx, lens) + bend;
  vec2 baseUv = clamp(basePx / size, vec2(0.0), vec2(1.0));

  // A hint of chromatic dispersion follows the bend direction.
  vec2 chroma = normalize(bend + vec2(0.00001, 0.00001)) * uChromatic;
  vec3 tint = vec3(uTintR, uTintG, uTintB);
  vec3 accent = vec3(uAccentR, uAccentG, uAccentB);
  vec4 sampleRed = sampleGlass(baseUv + chroma / size);
  vec4 sampleGreen = sampleGlass(baseUv);
  vec4 sampleBlue = sampleGlass(baseUv - chroma / size);
  // Premultiplied samples over the tint keep a transparent page from reading
  // as a black slab.
  vec3 colour = vec3(
    sampleRed.r + tint.r * (1.0 - sampleRed.a),
    sampleGreen.g + tint.g * (1.0 - sampleGreen.a),
    sampleBlue.b + tint.b * (1.0 - sampleBlue.a)
  );
  colour = mix(colour, tint, clamp(uTintA, 0.0, 1.0));
  colour += accent * lens * 0.08;

  // Directional specular on the upper rim plus a soft body shade.
  vec3 light = normalize(vec3(-0.55, -0.85, 0.0));
  float facing = clamp(dot(normal, light.xy), 0.0, 1.0);
  float topBias = 1.0 - smoothstep(halfSize.y * 0.25, halfSize.y, p.y);
  float rim = 1.0 - smoothstep(0.0, 1.6, interiorDepth);
  float highlight =
      rim * uSpecular * (0.25 + 0.75 * facing) * (0.35 + 0.65 * topBias);
  colour += vec3(highlight);

  float bodyShade = smoothstep(0.0, size.y, p.y);
  colour *= mix(1.03, 0.95, bodyShade);
  colour += accent * 0.02;

  fragColor = vec4(colour * inside, inside);
}

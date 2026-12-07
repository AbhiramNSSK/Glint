#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uMode;
uniform float uBrightness;
uniform float uContrast;
uniform float uSaturation;
uniform sampler2D uTexture;

out vec4 fragColor;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 invSize = 1.0 / max(uSize, vec2(1.0));
  vec2 uv = FlutterFragCoord() * invSize;
  vec4 src = texture(uTexture, uv);
  vec3 c = src.rgb;
  int mode = int(uMode + 0.5);

  if (mode == 1) {
    // Magic Color: local white-balance stretch + punchy document contrast
    vec3 nb = (
      texture(uTexture, clamp(uv + vec2(-12.0, 0.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(12.0, 0.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(0.0, -12.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(0.0, 12.0) * invSize, 0.0, 1.0)).rgb
    ) * 0.25;
    vec3 ratio = clamp(c / max(nb, vec3(0.25)), 0.0, 1.5);
    c = clamp((ratio - 0.5) * 1.45 + 0.55, 0.0, 1.0);
  } else if (mode == 2) {
    // B&W High-Contrast Document
    float g = luma(c);
    float localAvg = (
      luma(texture(uTexture, clamp(uv + vec2(-6.0, -6.0) * invSize, 0.0, 1.0)).rgb) +
      luma(texture(uTexture, clamp(uv + vec2(6.0, -6.0) * invSize, 0.0, 1.0)).rgb) +
      luma(texture(uTexture, clamp(uv + vec2(-6.0, 6.0) * invSize, 0.0, 1.0)).rgb) +
      luma(texture(uTexture, clamp(uv + vec2(6.0, 6.0) * invSize, 0.0, 1.0)).rgb)
    ) * 0.25;
    float bw = smoothstep(localAvg - 0.06, localAvg + 0.01, g);
    c = vec3(bw);
  } else if (mode == 3) {
    // Grayscale
    float g = luma(c);
    c = vec3(clamp((g - 0.5) * 1.18 + 0.52, 0.0, 1.0));
  } else if (mode == 4) {
    // Soft Tone
    float g = luma(c);
    c = mix(vec3(g), c, 0.72) * vec3(1.02, 1.0, 0.96);
  } else if (mode == 5) {
    // Illumination / Shadow & Finger Removal approximation for 60fps preview
    vec3 bg = (
      texture(uTexture, clamp(uv + vec2(-20.0, -20.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(20.0, -20.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(-20.0, 20.0) * invSize, 0.0, 1.0)).rgb +
      texture(uTexture, clamp(uv + vec2(20.0, 20.0) * invSize, 0.0, 1.0)).rgb
    ) * 0.25;
    c = clamp(c / max(bg, vec3(0.18)) * 0.94, 0.0, 1.0);
  } else if (mode == 6) {
    // Sharpen (3x3 unsharp kernel)
    vec3 n = texture(uTexture, clamp(uv + vec2(0.0, -1.0) * invSize, 0.0, 1.0)).rgb;
    vec3 s = texture(uTexture, clamp(uv + vec2(0.0, 1.0) * invSize, 0.0, 1.0)).rgb;
    vec3 e = texture(uTexture, clamp(uv + vec2(1.0, 0.0) * invSize, 0.0, 1.0)).rgb;
    vec3 w = texture(uTexture, clamp(uv + vec2(-1.0, 0.0) * invSize, 0.0, 1.0)).rgb;
    c = clamp(c * 2.2 - (n + s + e + w) * 0.3, 0.0, 1.0);
  } else if (mode == 7) {
    // Despeckle (cross median approximation)
    vec3 c1 = texture(uTexture, clamp(uv + vec2(-1.0, 0.0) * invSize, 0.0, 1.0)).rgb;
    vec3 c2 = texture(uTexture, clamp(uv + vec2(1.0, 0.0) * invSize, 0.0, 1.0)).rgb;
    vec3 c3 = texture(uTexture, clamp(uv + vec2(0.0, -1.0) * invSize, 0.0, 1.0)).rgb;
    vec3 c4 = texture(uTexture, clamp(uv + vec2(0.0, 1.0) * invSize, 0.0, 1.0)).rgb;
    vec3 avg = (c1 + c2 + c3 + c4) * 0.25;
    float diff = length(c - avg);
    c = mix(c, avg, smoothstep(0.06, 0.22, diff));
  }

  // Manual Brightness, Contrast & Saturation sliders
  c = (c - 0.5) * uContrast + 0.5 + uBrightness;
  float g = luma(c);
  c = mix(vec3(g), c, uSaturation);
  fragColor = vec4(clamp(c, 0.0, 1.0), src.a);
}

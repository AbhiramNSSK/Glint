#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uOffset;
uniform vec4 uTintColor;
uniform float uNoiseStrength;
uniform sampler2D uTexture;
uniform sampler2D uNoiseTex;

out vec4 fragColor;

vec2 sampleUv(vec2 p) {
  vec2 uv = clamp(p, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return uv;
}

void main() {
  vec2 invSize = 1.0 / max(uSize, vec2(1.0));
  vec2 uv = FlutterFragCoord() * invSize;
  vec2 hp = invSize * max(uOffset, 0.5);

  // 4-tap + cardinal Dual-Kawase upsample reconstruction
  vec4 sum = texture(uTexture, sampleUv(uv + vec2(-hp.x * 2.0, 0.0)));
  sum += texture(uTexture, sampleUv(uv + vec2(-hp.x, hp.y))) * 2.0;
  sum += texture(uTexture, sampleUv(uv + vec2(0.0, hp.y * 2.0)));
  sum += texture(uTexture, sampleUv(uv + vec2(hp.x, hp.y))) * 2.0;
  sum += texture(uTexture, sampleUv(uv + vec2(hp.x * 2.0, 0.0)));
  sum += texture(uTexture, sampleUv(uv + vec2(hp.x, -hp.y))) * 2.0;
  sum += texture(uTexture, sampleUv(uv + vec2(0.0, -hp.y * 2.0)));
  sum += texture(uTexture, sampleUv(uv + vec2(-hp.x, -hp.y))) * 2.0;

  vec3 blurred = (sum / 12.0).rgb;
  vec3 tinted = mix(blurred, uTintColor.rgb, uTintColor.a);

  // Tileable 64x64 2% monochrome noise overlay (GL_REPEAT via fract) to prevent OLED banding
  vec2 noiseUv = fract((FlutterFragCoord() + vec2(0.5)) / 64.0);
  float grain = texture(uNoiseTex, noiseUv).r - 0.5;
  vec3 finalRgb = clamp(tinted + vec3(grain * uNoiseStrength * 2.0), 0.0, 1.0);

  fragColor = vec4(finalRgb, 1.0);
}

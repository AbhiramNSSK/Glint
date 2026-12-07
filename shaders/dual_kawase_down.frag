#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uOffset;
uniform sampler2D uTexture;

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
  vec2 halfpixel = invSize * max(uOffset, 0.5);

  // 4-tap Dual-Kawase downsample + center weighted filter
  vec4 sum = texture(uTexture, sampleUv(uv)) * 4.0;
  sum += texture(uTexture, sampleUv(uv - halfpixel));
  sum += texture(uTexture, sampleUv(uv + halfpixel));
  sum += texture(uTexture, sampleUv(uv + vec2(halfpixel.x, -halfpixel.y)));
  sum += texture(uTexture, sampleUv(uv - vec2(halfpixel.x, -halfpixel.y)));

  fragColor = sum * 0.125;
}

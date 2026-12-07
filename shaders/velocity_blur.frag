#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uVelocity;
uniform float uTapCount;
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
  vec2 dir = uVelocity * invSize;

  vec4 acc = vec4(0.0);
  float total = 0.0;
  int taps = int(clamp(uTapCount, 2.0, 5.0));

  for (int i = 0; i < 5; i++) {
    if (i >= taps) break;
    float frac = (taps > 1) ? (float(i) / float(taps - 1) - 0.5) : 0.0;
    float weight = 1.0 - abs(frac) * 0.6;
    acc += texture(uTexture, sampleUv(uv + dir * frac)) * weight;
    total += weight;
  }

  fragColor = acc / max(total, 0.001);
}

#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uStrength;
uniform float uChromaThreshold;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord() / max(uSize, vec2(1.0));
  vec4 src = texture(uTexture, uv);
  vec3 c = src.rgb;

  // Compute saturation/chroma + local luminance contrast
  float maxC = max(c.r, max(c.g, c.b));
  float minC = min(c.r, min(c.g, c.b));
  float chroma = maxC - minC;
  float luma = dot(c, vec3(0.299, 0.587, 0.114));

  // Preserve embedded color photographs/diagrams (high chroma & midtone detail)
  // while inverting monochrome paper (#FFFFFF -> #090A0F) and dark ink (#000000 -> #F8FAFC).
  float isMonochrome = 1.0 - smoothstep(uChromaThreshold * 0.65, uChromaThreshold * 1.4, chroma);
  vec3 inverted = mix(vec3(0.035, 0.039, 0.059), vec3(0.973, 0.980, 0.988), 1.0 - luma);
  vec3 outRgb = mix(c, inverted, isMonochrome * clamp(uStrength, 0.0, 1.0));

  fragColor = vec4(outRgb, src.a);
}

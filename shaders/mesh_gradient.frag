#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uIsDark;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord() / max(uSize, vec2(1.0));
  float t = uTime * 0.22;

  // Low-frequency smooth orbital lobes for aurora mesh field
  vec2 p1 = vec2(0.25 + 0.18 * sin(t * 0.9), 0.25 + 0.15 * cos(t * 0.7));
  vec2 p2 = vec2(0.78 + 0.16 * cos(t * 0.6), 0.30 + 0.20 * sin(t * 0.8));
  vec2 p3 = vec2(0.50 + 0.22 * sin(t * 0.5 + 1.4), 0.82 + 0.14 * cos(t * 0.65));

  float w1 = exp(-dot(uv - p1, uv - p1) * 3.2);
  float w2 = exp(-dot(uv - p2, uv - p2) * 3.0);
  float w3 = exp(-dot(uv - p3, uv - p3) * 2.6);
  float wSum = max(w1 + w2 + w3 + 0.45, 0.001);

  // Light Theme ("Frosted Quartz"): luminous base + pastel cyan, lavender, warm peach
  vec3 lightBase = vec3(0.955, 0.968, 0.992);
  vec3 lightCyan = vec3(0.647, 0.953, 0.988);
  vec3 lightLavender = vec3(0.867, 0.839, 0.996);
  vec3 lightPeach = vec3(0.996, 0.843, 0.667);
  vec3 lightCol = (lightBase * 0.45 + lightCyan * w1 + lightLavender * w2 + lightPeach * w3) / wSum;

  // Dark Theme ("Obsidian Prism"): #090A0F base + iridescent indigo, magenta, teal
  vec3 darkBase = vec3(0.035, 0.039, 0.059);
  vec3 darkIndigo = vec3(0.192, 0.180, 0.506);
  vec3 darkMagenta = vec3(0.525, 0.098, 0.561);
  vec3 darkTeal = vec3(0.059, 0.463, 0.431);
  vec3 darkCol = (darkBase * 0.75 + darkIndigo * w1 * 0.65 + darkMagenta * w2 * 0.48 + darkTeal * w3 * 0.55) /
                 max(0.75 + w1 * 0.65 + w2 * 0.48 + w3 * 0.55, 0.001);

  vec3 col = mix(lightCol, darkCol, clamp(uIsDark, 0.0, 1.0));
  fragColor = vec4(col, 1.0);
}

#version 460 core
#include <flutter/runtime_effect.glsl>

// Lamplight: one sheet of paper, lit by the lamp in the carriage.
// Flat paper by day. By night a warm fan of light rises from uLamp.
// The falloff below is fitted to the reference frames and is mirrored in
// LampMachine.lightAt, which decides the ink color per letter.

uniform vec2 uLamp;    // lamp position, logical px
uniform float uTilt;   // beam lean, radians
uniform float uGlow;   // lamp power, 0..1
uniform float uDark;   // night amount, 0..1
uniform float uFeed;   // how far the paper has moved, logical px
uniform vec3 uPaper;   // paper by day
uniform vec3 uNight;   // paper by night, unlit
uniform vec3 uCore;    // paper right at the lamp
uniform float uShade;  // 1 = none, lower = darker

out vec4 fragColor;

float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float beam(vec2 p) {
  vec2 d = p - uLamp;
  float c = cos(uTilt);
  float s = sin(uTilt);
  d = vec2(c * d.x + s * d.y, -s * d.x + c * d.y);
  float up = -d.y;
  float r = length(d) / (122.0 * (0.35 + 0.65 * uGlow));
  float fall = min(1.0, 1.07 / (1.0 + pow(r, 2.35)));
  float a = atan(max(abs(d.x) - 14.0, 0.0), max(up, 0.001));
  float edge = 1.0 - smoothstep(0.98, 1.27, a);
  return fall * edge * smoothstep(-1.0, 3.0, up) * uGlow;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 g = vec2(p.x, p.y - uFeed) + 512.0;
  float tooth = (noise(g / 38.0) + 0.5 * noise(g / 9.0) - 0.75) * 0.020
              + (hash(floor(g * 2.0)) - 0.5) * 0.020;
  vec3 col = mix(uPaper, uNight, uDark);
  col = mix(col, uCore, beam(p));
  col += tooth * mix(1.0, 0.55, uDark);
  fragColor = vec4(clamp(col * uShade, 0.0, 1.0), 1.0);
}
